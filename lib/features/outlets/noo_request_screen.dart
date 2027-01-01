import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/config/app_config.dart';
import '../../core/config_providers.dart';
import '../../core/geo/location_guard.dart';
import '../../core/geo/location_service.dart';
import '../../core/media/photo_service.dart';
import '../../core/network/api_exception.dart';
import '../sync/sync_controller.dart';
import 'outlet_repository.dart';
import '../../core/theme/app_tokens.dart';

class NooRequestScreen extends ConsumerStatefulWidget {
  const NooRequestScreen({super.key});

  @override
  ConsumerState<NooRequestScreen> createState() => _NooRequestScreenState();
}

class _NooRequestScreenState extends ConsumerState<NooRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _uuid = const Uuid().v4();
  final _prospectName = TextEditingController();
  final _ownerName = TextEditingController();
  final _phone = TextEditingController();
  final _addressLine1 = TextEditingController();
  final _addressLine2 = TextEditingController();
  final _city = TextEditingController();
  final _pincode = TextEditingController();
  final _notes = TextEditingController();

  String? _territory;
  DeviceLocation? _location;
  Uint8List? _photo;
  bool _locating = false;
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _prospectName,
      _ownerName,
      _phone,
      _addressLine1,
      _addressLine2,
      _city,
      _pincode,
      _notes,
    ]) {
      controller.dispose();
    }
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
      final bytes = await ref.read(photoServiceProvider).takePhoto(frontCamera: false);
      if (!mounted) return;
      if (bytes != null) setState(() => _photo = bytes);
    } catch (e) {
      setState(() => _error = 'Gagal mengambil foto: $e');
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final location = _location;
    if (location == null) {
      setState(() => _error = 'Ambil lokasi GPS terlebih dahulu.');
      return;
    }
    final config = ref.read(sfaConfigProvider);
    final rejected = locationRejectionReason(
      location,
      config,
      actionLabel: 'Pengajuan outlet',
    );
    if (rejected != null) {
      setState(() => _error = rejected);
      return;
    }
    if (_photo == null) {
      setState(() => _error = 'Foto outlet wajib diambil.');
      return;
    }
    if (_territory == null || _territory!.isEmpty) {
      setState(() => _error = 'Wilayah (territory) wajib dipilih.');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      final payload = <String, dynamic>{
        'uuid': _uuid,
        'prospect_name': _prospectName.text.trim(),
        'address_line1': _addressLine1.text.trim(),
        'territory': _territory,
        'latitude': location.latitude,
        'longitude': location.longitude,
        'accuracy': location.accuracy,
        'device_time': location.timestamp.toIso8601String(),
        'is_mock_location': location.isMocked ? 1 : 0,
        'device_id': deviceId,
        'app_version': AppConfig.appVersion,
        if (_ownerName.text.trim().isNotEmpty) 'owner_name': _ownerName.text.trim(),
        if (_phone.text.trim().isNotEmpty) 'phone': _phone.text.trim(),
        if (_addressLine2.text.trim().isNotEmpty)
          'address_line2': _addressLine2.text.trim(),
        if (_city.text.trim().isNotEmpty) 'city': _city.text.trim(),
        if (_pincode.text.trim().isNotEmpty) 'pincode': _pincode.text.trim(),
        if (_notes.text.trim().isNotEmpty) 'notes': _notes.text.trim(),
      };
      final result = await ref
          .read(outletRepositoryProvider)
          .createRequest(
            payload,
            photoBytes: _photo,
            attachmentName: 'noo_$_uuid.jpg',
          );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      if (!mounted) return;
      final queued = result['queued'] == true;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(queued ? 'Tersimpan Offline' : 'Permintaan Terkirim'),
          content: Text(
            queued
                ? 'Permintaan outlet baru menunggu sinkronisasi. Pantau di menu Pengajuan Saya.'
                : 'Permintaan outlet baru ${result['name'] ?? ''} menunggu persetujuan Sales Manager.',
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

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final territories = profile?.territories ?? const <String>[];
    if (_territory == null && territories.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() => _territory = territories.first);
      });
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Ajukan Outlet Baru')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _prospectName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Outlet *',
                prefixIcon: Icon(Icons.storefront_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Nama outlet wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ownerName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nama Pemilik',
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                labelText: 'Telepon / WhatsApp',
                prefixIcon: Icon(Icons.phone_outlined),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressLine1,
              decoration: const InputDecoration(
                labelText: 'Alamat *',
                prefixIcon: Icon(Icons.location_on_outlined),
              ),
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Alamat wajib diisi' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _addressLine2,
              decoration: const InputDecoration(labelText: 'Alamat baris 2'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _city,
                    decoration: const InputDecoration(labelText: 'Kota / Kabupaten'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _pincode,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Kode Pos'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _territory,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Wilayah (Territory) *',
                prefixIcon: Icon(Icons.map_outlined),
              ),
              items: [
                for (final territory in territories)
                  DropdownMenuItem(value: territory, child: Text(territory)),
              ],
              onChanged: (value) => setState(() => _territory = value),
              validator: (value) =>
                  (value == null || value.isEmpty) ? 'Wilayah wajib dipilih' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notes,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Catatan',
                prefixIcon: Icon(Icons.notes),
              ),
            ),
            const SizedBox(height: 16),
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
                            label: Text(_photo == null ? 'Foto *' : 'Ganti Foto'),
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
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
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
              label: Text(_submitting ? 'Mengirim...' : 'Kirim Permintaan'),
            ),
            const SizedBox(height: 8),
            const Text(
              'Permintaan akan diverifikasi Sales Manager sebelum outlet dibuat.',
              style: TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}
