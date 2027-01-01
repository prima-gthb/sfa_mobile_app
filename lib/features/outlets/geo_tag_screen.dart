import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/config_providers.dart';
import '../../core/geo/location_guard.dart';
import '../../core/geo/location_service.dart';
import '../../core/media/photo_service.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import 'outlet_providers.dart';
import '../sync/sync_controller.dart';
import 'outlet_repository.dart';
import '../../core/theme/app_tokens.dart';

class GeoTagScreen extends ConsumerStatefulWidget {
  const GeoTagScreen({super.key, required this.customer});

  final String customer;

  @override
  ConsumerState<GeoTagScreen> createState() => _GeoTagScreenState();
}

class _GeoTagScreenState extends ConsumerState<GeoTagScreen> {
  final _uuid = const Uuid().v4();
  final _notes = TextEditingController();
  String _requestType = 'Update';
  DeviceLocation? _location;
  Uint8List? _photo;
  bool _locating = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  Future<void> _captureLocation() async {
    setState(() {
      _locating = true;
      _error = null;
    });
    try {
      final location = await ref.read(locationServiceProvider).currentPosition();
      if (!mounted) return;
      setState(() => _location = location);
    } on LocationException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _capturePhoto() async {
    try {
      final bytes =
          await ref.read(photoServiceProvider).takePhoto(frontCamera: false);
      if (!mounted) return;
      if (bytes != null) setState(() => _photo = bytes);
    } catch (e) {
      setState(() => _error = 'Gagal mengambil foto: $e');
    }
  }

  Future<void> _submit() async {
    final location = _location;
    if (location == null) {
      setState(() => _error = 'Ambil lokasi GPS terlebih dahulu.');
      return;
    }
    final config = ref.read(sfaConfigProvider);
    final rejected = locationRejectionReason(
      location,
      config,
      actionLabel: 'Pengajuan geo-tag',
    );
    if (rejected != null) {
      setState(() => _error = rejected);
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      final result = await ref
          .read(outletRepositoryProvider)
          .createGeoTag(
            {
              'uuid': _uuid,
              'customer': widget.customer,
              'latitude': location.latitude,
              'longitude': location.longitude,
              'accuracy': location.accuracy,
              'device_time': location.timestamp.toIso8601String(),
              'is_mock_location': location.isMocked ? 1 : 0,
              'device_id': deviceId,
              'app_version': AppConfig.appVersion,
              'request_type': _requestType,
              if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
            },
            photoBytes: _photo,
            attachmentName: _photo == null ? null : 'geotag_$_uuid.jpg',
          );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      if (!mounted) return;
      final queued = result['queued'] == true;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(queued ? 'Tersimpan Offline' : 'Usulan Geo-tag Terkirim'),
          content: Text(
            queued
                ? 'Usulan geo-tag menunggu sinkronisasi. Pantau di menu Pengajuan Saya.'
                : 'Usulan ${result['name'] ?? ''} menunggu persetujuan Sales Manager.',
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
      Navigator.of(context).pop(result);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  double? _distanceToExisting(double? lat, double? lng, DeviceLocation? loc) {
    if (lat == null || lng == null || loc == null) return null;
    return const Distance().as(
      LengthUnit.Meter,
      LatLng(lat, lng),
      LatLng(loc.latitude, loc.longitude),
    );
  }

  @override
  Widget build(BuildContext context) {
    final detailAsync =
        ref.watch(outletDetailProvider(widget.customer));
    final outlet = detailAsync.asData?.value.outlet;
    if (outlet != null && outlet.hasCoordinates && _requestType == 'Set') {
      // existing coordinates exist; keep Update
    }
    final existingLat = outlet?.latitude;
    final existingLng = outlet?.longitude;
    final distance = _distanceToExisting(existingLat, existingLng, _location);

    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Geo-tag')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (detailAsync.isLoading)
            const LinearProgressIndicator()
          else if (outlet != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.storefront),
                title: Text(outlet.customerName),
                subtitle: Text(
                  outlet.hasCoordinates
                      ? 'Koordinat saat ini: ${outlet.latitude!.toStringAsFixed(6)}, '
                          '${outlet.longitude!.toStringAsFixed(6)}'
                      : 'Outlet belum memiliki koordinat',
                ),
              ),
            ),
          const SizedBox(height: 12),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'Set', label: Text('Set Baru')),
              ButtonSegment(value: 'Update', label: Text('Perbarui')),
            ],
            selected: {_requestType},
            onSelectionChanged: (selection) =>
                setState(() => _requestType = selection.first),
          ),
          const SizedBox(height: 12),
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
                              ? 'Lokasi belum diambil'
                              : '${_location!.latitude.toStringAsFixed(6)}, '
                                  '${_location!.longitude.toStringAsFixed(6)} '
                                  '(±${_location!.accuracy.toStringAsFixed(0)} m)',
                        ),
                      ),
                    ],
                  ),
                  if (distance != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Jarak dari koordinat outlet: ${formatMeters(distance)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                  if (_location?.isMocked ?? false)
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Text(
                        'Mock location terdeteksi — akan ditolak server.',
                        style: TextStyle(color: AppTokens.danger, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _locating ? null : _captureLocation,
                          icon: _locating
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.gps_fixed),
                          label: const Text('Ambil Lokasi'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _capturePhoto,
                          icon: const Icon(Icons.photo_camera_outlined),
                          label: Text(_photo == null ? 'Foto' : 'Ganti Foto'),
                        ),
                      ),
                    ],
                  ),
                  if (_photo != null) ...[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.memory(
                        _photo!,
                        height: 140,
                        width: double.infinity,
                        fit: BoxFit.cover,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notes,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Catatan',
              prefixIcon: Icon(Icons.notes),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _submitting ? null : _submit,
            icon: _submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.send),
            label: Text(_submitting ? 'Mengirim...' : 'Kirim Usulan'),
          ),
          const SizedBox(height: 8),
          const Text(
            'Usulan geo-tag akan diverifikasi Sales Manager sebelum diterapkan ke outlet.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
