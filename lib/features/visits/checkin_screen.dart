import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/config_providers.dart';
import '../../core/geo/location_guard.dart';
import '../../core/geo/location_service.dart';
import '../../core/media/photo_service.dart';
import '../../core/models/visit.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/utils/format.dart';
import '../outlets/outlet_providers.dart';
import '../sync/sync_controller.dart';
import '../sync/sync_repository.dart';
import 'visit_providers.dart';
import 'visit_repository.dart';
import '../../core/theme/app_tokens.dart';

class CheckinScreen extends ConsumerStatefulWidget {
  const CheckinScreen({
    super.key,
    required this.customer,
    this.routePlanStop,
  });

  final String customer;
  final String? routePlanStop;

  @override
  ConsumerState<CheckinScreen> createState() => _CheckinScreenState();
}

class _CheckinScreenState extends ConsumerState<CheckinScreen> {
  final _uuid = const Uuid().v4();
  final _notes = TextEditingController();
  DeviceLocation? _location;
  Uint8List? _watermarkedPhoto;
  String? _uploadedPhotoUrl;
  bool _locating = false;
  bool _capturing = false;
  bool _submitting = false;
  int _step = 0;
  String? _error;

  static const _stepTitles = ['Lokasi', 'Selfie', 'Check-in'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshLocation());
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _refreshLocation() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final location = await ref.read(locationServiceProvider).currentPosition();
      if (!mounted) return;
      setState(() => _location = location);
    } on LocationException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _captureSelfie() async {
    setState(() {
      _capturing = true;
      _error = null;
    });
    try {
      var location = _location;
      if (location == null) {
        location = await ref.read(locationServiceProvider).currentPosition();
        if (!mounted) return;
        setState(() => _location = location);
      }
      final bytes =
          await ref.read(photoServiceProvider).takePhoto(frontCamera: true);
      if (bytes == null || !mounted) return;
      final outletName = ref
              .read(outletDetailProvider(widget.customer))
              .asData
              ?.value
              .outlet
              .customerName ??
          widget.customer;
      final stamped = addWatermarkToJpeg(
        bytes,
        WatermarkInfo(
          kind: 'CHECK-IN',
          outletName: outletName,
          latitude: location.latitude,
          longitude: location.longitude,
          accuracy: location.accuracy,
          time: DateTime.now(),
        ).toLines(),
      );
      setState(() {
        _watermarkedPhoto = stamped;
        _uploadedPhotoUrl = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal mengambil selfie: $e');
    } finally {
      if (mounted) setState(() => _capturing = false);
    }
  }

  Future<void> _submit() async {
    final location = _location;
    final config = ref.read(sfaConfigProvider);
    if (location == null) {
      setState(() => _error = 'Lokasi GPS belum tersedia. Ambil lokasi terlebih dahulu.');
      return;
    }
    final rejected = locationRejectionReason(
      location,
      config,
      actionLabel: 'Check-in',
    );
    if (rejected != null) {
      setState(() => _error = rejected);
      return;
    }
    if (config.requirePhoto && (_watermarkedPhoto == null && _uploadedPhotoUrl == null)) {
      setState(() => _error = 'Selfie check-in wajib diambil.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      var photoUrl = _uploadedPhotoUrl;
      if (photoUrl == null && _watermarkedPhoto != null) {
        photoUrl = await ref.read(apiClientProvider).uploadFile(
              _watermarkedPhoto!,
              filename: 'checkin_$_uuid.jpg',
            );
        _uploadedPhotoUrl = photoUrl;
      }
      final deviceId = await ref.read(deviceIdProvider.future);
      final payload = <String, dynamic>{
        'uuid': _uuid,
        'customer': widget.customer,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'accuracy': location.accuracy,
        'checkin_device_time': location.timestamp.toIso8601String(),
        'is_mock_location': location.isMocked ? 1 : 0,
        'gps_status': location.gpsStatus,
        'device_id': deviceId,
        'app_version': AppConfig.appVersion,
        'photo': ?photoUrl,
        if (widget.routePlanStop != null) 'route_plan_stop': widget.routePlanStop,
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      };
      final visit = await ref.read(visitRepositoryProvider).checkin(payload);
      ref.invalidate(todayRouteProvider);
      ref.invalidate(visitsProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Check-in berhasil di ${visit.customerName ?? widget.customer}.')),
      );
      context.pushReplacement('/visit/${Uri.encodeComponent(visit.name)}');
    } on ApiException catch (e) {
      if (e.isNetwork && mounted) {
        await _queueOffline(e.message);
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _queueOffline(String reason) async {
    final location = _location;
    if (location == null) {
      if (mounted) setState(() => _error = reason);
      return;
    }
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      final payload = <String, dynamic>{
        'uuid': _uuid,
        'customer': widget.customer,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'accuracy': location.accuracy,
        'checkin_device_time': location.timestamp.toIso8601String(),
        'is_mock_location': location.isMocked ? 1 : 0,
        'gps_status': location.gpsStatus,
        'device_id': deviceId,
        'app_version': AppConfig.appVersion,
        if (widget.routePlanStop != null) 'route_plan_stop': widget.routePlanStop,
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
        'photo': ?_uploadedPhotoUrl,
      };
      await ref.read(syncRepositoryProvider).enqueue(
            opType: 'visit_checkin',
            payload: payload,
            opUuid: _uuid,
            photoBytes: _uploadedPhotoUrl == null ? _watermarkedPhoto : null,
            attachmentName:
                (_uploadedPhotoUrl == null && _watermarkedPhoto != null)
                    ? 'checkin_$_uuid.jpg'
                    : null,
          );
      final outletName = ref
              .read(outletDetailProvider(widget.customer))
              .asData
              ?.value
              .outlet
              .customerName ??
          widget.customer;
      final localVisit = Visit(
        name: _uuid,
        uuid: _uuid,
        customer: widget.customer,
        customerName: outletName,
        status: 'Checked In',
        geoStatus: 'Menunggu Sinkron',
        checkinTime: location.timestamp,
        checkinLatitude: location.latitude,
        checkinLongitude: location.longitude,
        checkinAccuracy: location.accuracy,
        checkinPhoto: _uploadedPhotoUrl,
        routePlanStop: widget.routePlanStop,
        notes: _notes.text.trim().isEmpty ? null : _notes.text.trim(),
      );
      await ref.read(visitRepositoryProvider).cacheVisit(localVisit);
      ref.invalidate(visitsProvider);
      ref.invalidate(todayRouteProvider);
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal menyimpan antrean offline: $e');
      return;
    }
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Check-in Tersimpan Offline'),
        content: const Text(
          'Lokasi dan selfie tersimpan di perangkat. Anda tetap dapat membuat order dan check-out offline. Data akan disinkronkan otomatis saat online.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    context.pushReplacement('/visit/${Uri.encodeComponent(_uuid)}');
  }

  double? _distanceToOutlet(double? lat, double? lng) {
    final location = _location;
    if (lat == null || lng == null || location == null) return null;
    return const Distance().as(
      LengthUnit.Meter,
      LatLng(lat, lng),
      LatLng(location.latitude, location.longitude),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync = ref.watch(outletDetailProvider(widget.customer));
    final config = ref.watch(sfaConfigProvider);
    final outlet = detailAsync.asData?.value.outlet;
    final distance = _distanceToOutlet(outlet?.latitude, outlet?.longitude);
    final theme = Theme.of(context);
    final canProceedLocation = _location != null &&
        !(_location!.isMocked && config.mockLocationAction == 'block') &&
        (config.minGpsAccuracyMeters <= 0 ||
            _location!.accuracy <= config.minGpsAccuracyMeters);
    final photoReady =
        !config.requirePhoto || _watermarkedPhoto != null || _uploadedPhotoUrl != null;

    return Scaffold(
      appBar: AppBar(title: const Text('Check-in Kunjungan')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: const CircleAvatar(child: Icon(Icons.storefront)),
              title: Text(
                outlet?.customerName ?? widget.customer,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                [
                  widget.customer,
                  if (widget.routePlanStop != null) 'Stop: ${widget.routePlanStop}',
                ].join(' • '),
              ),
            ),
          ),
          if (detailAsync.isLoading) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Langkah ${_step + 1} dari 3 • ${_stepTitles[_step]}',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(value: (_step + 1) / 3),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (_step == 0) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.my_location, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _location == null
                                ? (_locating
                                    ? 'Mengambil lokasi...'
                                    : 'Lokasi belum diambil')
                                : '${_location!.latitude.toStringAsFixed(6)}, '
                                    '${_location!.longitude.toStringAsFixed(6)} '
                                    '(±${_location!.accuracy.toStringAsFixed(0)} m)',
                          ),
                        ),
                      ],
                    ),
                    if (distance != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.social_distance,
                            size: 18,
                            color: distance > config.maxCheckinDistanceMeters
                                ? AppTokens.warning
                                : AppTokens.success,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Jarak ke outlet: ${formatMeters(distance)} '
                              '(batas ${config.maxCheckinDistanceMeters.toStringAsFixed(0)} m)',
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (distance != null && distance > config.maxCheckinDistanceMeters)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          config.allowCheckinOutsideRadius
                              ? 'Di luar radius — kunjungan akan ditandai "Outside Radius".'
                              : 'Di luar radius — server akan menolak check-in.',
                          style: TextStyle(
                            color: config.allowCheckinOutsideRadius
                                ? AppTokens.warning
                                : AppTokens.danger,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    if ((_location?.isMocked ?? false))
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          config.mockLocationAction == 'block'
                              ? 'Mock location terdeteksi — check-in akan ditolak.'
                              : 'Mock location terdeteksi — akan dicatat sebagai pelanggaran.',
                          style: TextStyle(color: AppTokens.danger, fontSize: 12),
                        ),
                      ),
                    if (_location != null &&
                        _location!.accuracy > config.minGpsAccuracyMeters)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          'Akurasi GPS rendah (±${_location!.accuracy.toStringAsFixed(0)} m). '
                          'Disarankan ≤ ${config.minGpsAccuracyMeters.toStringAsFixed(0)} m.',
                          style: TextStyle(color: AppTokens.warning, fontSize: 12),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        key: const Key('checkinLocateButton'),
                        onPressed: _locating ? null : _refreshLocation,
                        icon: _locating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.gps_fixed),
                        label: Text(
                          _location == null ? 'Ambil Lokasi' : 'Ambil Ulang Lokasi',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null) _errorText(theme),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('checkinNextToSelfieButton'),
                onPressed:
                    canProceedLocation ? () => setState(() => _step = 1) : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Lanjut ke Selfie'),
              ),
            ),
          ],
          if (_step == 1) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Selfie dengan timemark waktu, lokasi, dan outlet.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    if (_watermarkedPhoto != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _watermarkedPhoto!,
                          height: 220,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Container(
                        constraints: const BoxConstraints(minHeight: 140),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: theme.dividerColor),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.camera_front_outlined, size: 36),
                              SizedBox(height: 8),
                              Text(
                                'Selfie bertimemark (waktu, lokasi, outlet)',
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('checkinSelfieButton'),
                        onPressed: _capturing ? null : _captureSelfie,
                        icon: _capturing
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.camera_front_outlined),
                        label: Text(
                          _watermarkedPhoto == null
                              ? 'Ambil Selfie'
                              : 'Ganti Selfie',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_error != null) _errorText(theme),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('checkinNextToSubmitButton'),
                onPressed: photoReady
                    ? () => setState(() {
                          _error = null;
                          _step = 2;
                        })
                    : null,
                icon: const Icon(Icons.arrow_forward),
                label: const Text('Lanjut ke Check-in'),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => setState(() {
                  _error = null;
                  _step = 0;
                }),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Lokasi'),
              ),
            ),
          ],
          if (_step == 2) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ringkasan Check-in',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _location == null
                          ? 'Lokasi: belum diambil'
                          : 'Lokasi: ${_location!.latitude.toStringAsFixed(6)}, '
                              '${_location!.longitude.toStringAsFixed(6)} '
                              '(±${_location!.accuracy.toStringAsFixed(0)} m)',
                    ),
                    if (distance != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'Jarak ke outlet: ${formatMeters(distance)}',
                        ),
                      ),
                    const SizedBox(height: 8),
                    if (_watermarkedPhoto != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(
                          _watermarkedPhoto!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      const Text('Selfie: tidak diambil'),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan kunjungan (opsional)',
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            if (_error != null) _errorText(theme),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                key: const Key('checkinSubmitButton'),
                onPressed: _submitting ? null : _submit,
                icon: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.add_location_alt),
                label: Text(
                  _submitting ? 'Mengirim check-in...' : 'Kirim Check-in',
                ),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _submitting
                    ? null
                    : () => setState(() {
                          _error = null;
                          _step = 1;
                        }),
                icon: const Icon(Icons.arrow_back),
                label: const Text('Kembali ke Selfie'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _errorText(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
    );
  }
}
