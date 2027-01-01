import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/config_providers.dart';
import '../../core/geo/location_guard.dart';
import '../../core/geo/location_service.dart';
import '../../core/media/photo_service.dart';
import '../../core/models/visit.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/providers.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../sync/sync_controller.dart';
import '../sync/sync_repository.dart';
import 'visit_providers.dart';
import 'visit_repository.dart';

class VisitDetailScreen extends ConsumerStatefulWidget {
  const VisitDetailScreen({super.key, required this.name});

  final String name;

  @override
  ConsumerState<VisitDetailScreen> createState() => _VisitDetailScreenState();
}

class _VisitDetailScreenState extends ConsumerState<VisitDetailScreen> {
  final _reasonNotes = TextEditingController();
  final _salesOrder = TextEditingController();
  final _salesInvoice = TextEditingController();

  DeviceLocation? _location;
  Uint8List? _watermarkedPhoto;
  String? _uploadedPhotoUrl;
  bool _hasOrder = false;
  String? _noOrderReason;
  bool _locating = false;
  bool _capturing = false;
  bool _submitting = false;
  String? _error;
  String? _syncedSalesOrder;

  void _syncSalesOrderFromVisit(Visit visit) {
    final so = visit.salesOrder ?? '';
    if (_syncedSalesOrder == so) return;
    _syncedSalesOrder = so;
    if (_salesOrder.text == so) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      setState(() {
        _salesOrder.text = so;
        if (so.isNotEmpty) _hasOrder = true;
      });
    });
  }

  Future<void> _openOrder(Visit visit) async {
    await context.push(
      '/order-new?customer=${Uri.encodeQueryComponent(visit.customer!)}'
      '&name=${Uri.encodeQueryComponent(visit.customerName ?? visit.customer!)}'
      '&visit=${Uri.encodeQueryComponent(visit.isLocal ? visit.uuid! : visit.name)}',
    );
    if (!mounted) return;
    try {
      final updated = await ref.read(visitRepositoryProvider).detail(visit.name);
      if (!mounted) return;
      final so = updated.salesOrder ?? '';
      if (so.isNotEmpty) {
        setState(() {
          _salesOrder.text = so;
          _hasOrder = true;
        });
        _syncedSalesOrder = so;
      }
      ref.invalidate(visitDetailProvider(widget.name));
    } catch (_) {
      ref.invalidate(visitDetailProvider(widget.name));
    }
  }

  @override
  void dispose() {
    _reasonNotes.dispose();
    _salesOrder.dispose();
    _salesInvoice.dispose();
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

  Future<void> _captureSelfie(String outletName) async {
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
      final stamped = addWatermarkToJpeg(
        bytes,
        WatermarkInfo(
          kind: 'CHECK-OUT',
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

  Future<void> _submitCheckout(Visit visit) async {
    final location = _location;
    final config = ref.read(sfaConfigProvider);
    if (location == null) {
      setState(() => _error = 'Lokasi GPS belum tersedia. Ambil lokasi terlebih dahulu.');
      return;
    }
    final rejected = locationRejectionReason(
      location,
      config,
      actionLabel: 'Check-out',
    );
    if (rejected != null) {
      setState(() => _error = rejected);
      return;
    }
    if (config.requirePhoto && _watermarkedPhoto == null && _uploadedPhotoUrl == null) {
      setState(() => _error = 'Selfie check-out wajib diambil.');
      return;
    }
    if (!_hasOrder && config.requireReasonNoOrder && (_noOrderReason == null || _noOrderReason!.isEmpty)) {
      setState(() => _error = 'Alasan tidak order wajib dipilih.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      if (visit.isLocal) {
        await _queueCheckoutOffline(visit);
        return;
      }
      var photoUrl = _uploadedPhotoUrl;
      if (photoUrl == null && _watermarkedPhoto != null) {
        photoUrl = await ref.read(apiClientProvider).uploadFile(
              _watermarkedPhoto!,
              filename: 'checkout_${visit.name}.jpg',
            );
        _uploadedPhotoUrl = photoUrl;
      }
      final payload = <String, dynamic>{
        'name': visit.name,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'accuracy': location.accuracy,
        'checkout_device_time': location.timestamp.toIso8601String(),
        'is_mock_location': location.isMocked ? 1 : 0,
        'has_order': _hasOrder ? 1 : 0,
        'photo': ?photoUrl,
        if (!_hasOrder && _noOrderReason != null) 'no_order_reason': _noOrderReason,
        if (_reasonNotes.text.trim().isNotEmpty)
          'no_order_notes': _reasonNotes.text.trim(),
        if (_hasOrder && _salesOrder.text.trim().isNotEmpty)
          'sales_order': _salesOrder.text.trim(),
        if (_hasOrder && _salesInvoice.text.trim().isNotEmpty)
          'sales_invoice': _salesInvoice.text.trim(),
      };
      await ref.read(visitRepositoryProvider).checkout(payload);
      ref.invalidate(visitDetailProvider(widget.name));
      ref.invalidate(visitsProvider);
      ref.invalidate(todayRouteProvider);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Check-out selesai. Kunjungan tersimpan.')),
      );
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/home');
      }
    } on ApiException catch (e) {
      if (e.isNetwork && mounted) {
        await _queueCheckoutOffline(visit);
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _queueCheckoutOffline(Visit visit) async {
    final location = _location;
    if (location == null) {
      if (mounted) setState(() => _error = 'Lokasi GPS belum tersedia.');
      return;
    }
    final opUuid = const Uuid().v4();
    try {
      final payload = <String, dynamic>{
        if (visit.isLocal) 'uuid': visit.uuid! else 'name': visit.name,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'accuracy': location.accuracy,
        'checkout_device_time': location.timestamp.toIso8601String(),
        'is_mock_location': location.isMocked ? 1 : 0,
        'has_order': _hasOrder ? 1 : 0,
        if (!_hasOrder && _noOrderReason != null) 'no_order_reason': _noOrderReason,
        if (_reasonNotes.text.trim().isNotEmpty)
          'no_order_notes': _reasonNotes.text.trim(),
        if (_hasOrder && _salesOrder.text.trim().isNotEmpty)
          'sales_order': _salesOrder.text.trim(),
        if (_hasOrder && _salesInvoice.text.trim().isNotEmpty)
          'sales_invoice': _salesInvoice.text.trim(),
        'photo': ?_uploadedPhotoUrl,
      };
      await ref.read(syncRepositoryProvider).enqueue(
            opType: 'visit_checkout',
            payload: payload,
            opUuid: opUuid,
            photoBytes: _uploadedPhotoUrl == null ? _watermarkedPhoto : null,
            attachmentName:
                (_uploadedPhotoUrl == null && _watermarkedPhoto != null)
                    ? 'checkout_${visit.name}.jpg'
                    : null,
          );
      if (visit.isLocal) {
        final updated = Visit.fromJson({
          ...visit.toJson(),
          'status': 'Completed',
          'checkout_time': location.timestamp.toIso8601String(),
          'checkout_latitude': location.latitude,
          'checkout_longitude': location.longitude,
          'has_order': _hasOrder ? 1 : 0,
          if (!_hasOrder && _noOrderReason != null)
            'no_order_reason': _noOrderReason,
          if (_reasonNotes.text.trim().isNotEmpty)
            'no_order_notes': _reasonNotes.text.trim(),
          if (_hasOrder && _salesOrder.text.trim().isNotEmpty)
            'sales_order': _salesOrder.text.trim(),
          if (_hasOrder && _salesInvoice.text.trim().isNotEmpty)
            'sales_invoice': _salesInvoice.text.trim(),
        });
        await ref.read(visitRepositoryProvider).cacheVisit(updated);
        ref.invalidate(visitDetailProvider(visit.name));
        ref.invalidate(visitsProvider);
        ref.invalidate(todayRouteProvider);
      }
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
        title: const Text('Check-out Tersimpan Offline'),
        content: const Text(
          'Data check-out dan selfie tersimpan di perangkat. Akan disinkronkan otomatis saat online.',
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
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final visitAsync = ref.watch(visitDetailProvider(widget.name));
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Kunjungan')),
      body: visitAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(visitDetailProvider(widget.name)),
        ),
        data: (visit) => _buildContent(visit),
      ),
    );
  }

  Widget _buildContent(Visit visit) {
    final config = ref.watch(sfaConfigProvider);
    final isCompleted = visit.isCompleted;
    _syncSalesOrderFromVisit(visit);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(visitDetailProvider(widget.name));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTokens.primarySoft,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppTokens.primaryBorder),
                        ),
                        child: const Icon(
                          Icons.storefront_outlined,
                          size: 19,
                          color: AppTokens.primaryDark,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              visit.customerName ?? visit.customer ?? '-',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: AppTokens.text,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '${visit.name} • ${visit.status ?? '-'}',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  StatusChip(
                    label: visit.geoStatus ?? '-',
                    tone: visit.geoStatus == 'Within Radius'
                        ? AppStatusTone.success
                        : visit.geoStatus == 'Outside Radius'
                        ? AppStatusTone.danger
                        : AppStatusTone.neutral,
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.login),
                  title: Text('Check-in: ${formatDateTime(visit.checkinTime)}'),
                  subtitle: Text(
                    [
                      if (visit.checkinLatitude != null && visit.checkinLongitude != null)
                        '${visit.checkinLatitude!.toStringAsFixed(6)}, ${visit.checkinLongitude!.toStringAsFixed(6)}',
                      if (visit.checkinAccuracy != null)
                        '±${visit.checkinAccuracy!.toStringAsFixed(0)} m',
                      if (visit.checkinDistanceM != null)
                        'jarak ${formatMeters(visit.checkinDistanceM)}',
                    ].join(' • '),
                  ),
                ),
                if (visit.checkoutTime != null)
                  ListTile(
                    leading: const Icon(Icons.logout),
                    title: Text('Check-out: ${formatDateTime(visit.checkoutTime)}'),
                    subtitle: Text(
                      [
                        if (visit.checkoutLatitude != null && visit.checkoutLongitude != null)
                          '${visit.checkoutLatitude!.toStringAsFixed(6)}, ${visit.checkoutLongitude!.toStringAsFixed(6)}',
                        if (visit.durationMinutes != null)
                          'durasi ${formatDurationMinutes(visit.durationMinutes)}',
                      ].join(' • '),
                    ),
                  ),
                if (isCompleted)
                  ListTile(
                    leading: Icon(
                      visit.hasOrder ? Icons.shopping_cart : Icons.block,
                      color: visit.hasOrder ? AppTokens.success : AppTokens.warning,
                    ),
                    title: Text(visit.hasOrder ? 'Ada order' : 'Tidak ada order'),
                    subtitle: Text(
                      [
                        if (visit.noOrderReason != null) visit.noOrderReason!,
                        if (visit.salesOrder != null) 'SO: ${visit.salesOrder}',
                        if (visit.salesInvoice != null) 'SI: ${visit.salesInvoice}',
                      ].join(' • '),
                    ),
                  ),
                if (visit.forceClosed)
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings_outlined),
                    title: const Text('Ditutup supervisor'),
                    subtitle: Text(
                      [
                        if (visit.forceClosedAt != null)
                          formatDateTime(visit.forceClosedAt),
                        if (visit.forceCloseReason != null &&
                            visit.forceCloseReason!.isNotEmpty)
                          visit.forceCloseReason!,
                      ].join(' • '),
                    ),
                  ),
                if (visit.notes != null && visit.notes!.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.notes),
                    title: const Text('Catatan'),
                    subtitle: Text(visit.notes!),
                  ),
              ],
            ),
          ),
          if (isCompleted)
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Kunjungan selesai. Data hanya dapat dibaca.',
                textAlign: TextAlign.center,
              ),
            )
          else ...[
            if (visit.customer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: OutlinedButton.icon(
                  onPressed: () => _openOrder(visit),
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Buat Order'),
                ),
              ),
            const Divider(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(
                'Check-out',
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            const SizedBox(height: 8),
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
                                ? (_locating ? 'Mengambil lokasi...' : 'Lokasi belum diambil')
                                : '${_location!.latitude.toStringAsFixed(6)}, '
                                    '${_location!.longitude.toStringAsFixed(6)} '
                                    '(±${_location!.accuracy.toStringAsFixed(0)} m)',
                          ),
                        ),
                      ],
                    ),
                    if (_location?.isMocked ?? false)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(
                          config.mockLocationAction == 'block'
                              ? 'Mock location terdeteksi — check-out akan ditolak.'
                              : 'Mock location terdeteksi — akan dicatat sebagai pelanggaran.',
                          style: const TextStyle(color: AppTokens.danger, fontSize: 11.5),
                        ),
                      ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _locating ? null : _refreshLocation,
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
                          child: FilledButton.tonalIcon(
                            onPressed: _capturing
                                ? null
                                : () => _captureSelfie(
                                      visit.customerName ?? visit.customer ?? widget.name,
                                    ),
                            icon: _capturing
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Icon(Icons.camera_front_outlined),
                            label: Text(
                              _watermarkedPhoto == null ? 'Ambil Selfie' : 'Ganti Selfie',
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_watermarkedPhoto != null) ...[
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _watermarkedPhoto!,
                          height: 180,
                          width: double.infinity,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Ada order'),
                      subtitle: const Text('Aktifkan bila kunjungan menghasilkan order'),
                      value: _hasOrder,
                      onChanged: (value) => setState(() => _hasOrder = value),
                    ),
                    if (_hasOrder) ...[
                      TextField(
                        controller: _salesOrder,
                        decoration: InputDecoration(
                          labelText: 'Nomor Sales Order (opsional)',
                          helperText: visit.isLocal
                              ? 'Terisi otomatis saat sinkron.'
                              : 'Terisi otomatis dari order kunjungan.',
                          prefixIcon: const Icon(Icons.receipt_long_outlined),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _salesInvoice,
                        decoration: const InputDecoration(
                          labelText: 'Nomor Sales Invoice (opsional)',
                          prefixIcon: Icon(Icons.description_outlined),
                        ),
                      ),
                    ] else ...[
                      DropdownButtonFormField<String>(
                        initialValue: _noOrderReason,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Alasan tidak order',
                          prefixIcon: Icon(Icons.report_problem_outlined),
                        ),
                        items: [
                          for (final reason in config.visitNoOrderReasons)
                            DropdownMenuItem(
                              value: reason,
                              child: Text(
                                reason,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (value) => setState(() => _noOrderReason = value),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _reasonNotes,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Catatan alasan (opsional)',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: FilledButton.icon(
                onPressed: _submitting ? null : () => _submitCheckout(visit),
                icon: _submitting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.logout),
                label: Text(_submitting ? 'Mengirim check-out...' : 'Kirim Check-out'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
