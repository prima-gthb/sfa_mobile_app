import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../config/app_config.dart';
import '../storage/session_store.dart';
import 'printer_service.dart';
import 'receipt_builder.dart';
import 'receipt_data.dart';
import '../../core/theme/app_tokens.dart';

class ReceiptPrintPanel extends ConsumerStatefulWidget {
  const ReceiptPrintPanel({
    super.key,
    required this.data,
    this.successMessage = 'Nota 58 mm dikirim ke printer.',
  });

  final ReceiptData data;
  final String successMessage;

  @override
  ConsumerState<ReceiptPrintPanel> createState() => _ReceiptPrintPanelState();
}

class _ReceiptPrintPanelState extends ConsumerState<ReceiptPrintPanel> {
  List<PrinterDevice> _devices = const [];
  String? _selectedMac;
  bool _loadingDevices = false;
  bool _printing = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final saved = await ref.read(sessionStoreProvider).read(AppConfig.keyPrinterMac);
      if (mounted) setState(() => _selectedMac = saved);
      await _loadDevices();
    });
  }

  Future<void> _loadDevices() async {
    setState(() {
      _loadingDevices = true;
      _message = null;
    });
    try {
      final service = ref.read(printerServiceProvider);
      final enabled = await service.bluetoothEnabled;
      final permission = await service.permissionGranted;
      final devices = await service.pairedDevices();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _selectedMac ??= devices.isNotEmpty ? devices.first.macAddress : null;
        if (!permission) {
          _message = 'Izin Bluetooth belum diberikan. Aktifkan izin Bluetooth/Perangkat Terdekat.';
        } else if (!enabled) {
          _message = 'Bluetooth tidak aktif. Aktifkan Bluetooth terlebih dahulu.';
        } else if (devices.isEmpty) {
          _message = 'Belum ada printer Bluetooth yang dipasangkan di perangkat.';
        }
      });
    } catch (e) {
      if (mounted) setState(() => _message = 'Gagal membaca daftar printer: $e');
    } finally {
      if (mounted) setState(() => _loadingDevices = false);
    }
  }

  Future<void> _print() async {
    if (_printing) return;
    final mac = _selectedMac;
    if (mac == null || mac.isEmpty) {
      setState(() => _message = 'Pilih printer Bluetooth terlebih dahulu.');
      return;
    }
    setState(() {
      _printing = true;
      _message = null;
    });
    try {
      final bytes = await buildEscPosReceipt(widget.data);
      final service = ref.read(printerServiceProvider);
      if (!await service.permissionGranted) {
        throw Exception('Izin Bluetooth belum diberikan.');
      }
      if (!await service.bluetoothEnabled) {
        throw Exception('Bluetooth tidak aktif.');
      }
      var connected = await service.connectionStatus;
      if (!connected) {
        connected = await service.connect(mac);
      }
      if (!connected) {
        throw Exception('Gagal terhubung ke printer $mac.');
      }
      final ok = await service.writeBytes(bytes);
      if (!ok) {
        throw Exception('Printer menolak data nota.');
      }
      await ref.read(sessionStoreProvider).write(AppConfig.keyPrinterMac, mac);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.successMessage)),
      );
      setState(() => _message = 'Nota berhasil dicetak.');
    } catch (e) {
      if (mounted) setState(() => _message = e.toString());
    } finally {
      if (mounted) setState(() => _printing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: SelectableText(
              data.previewText(),
              style: const TextStyle(fontFamily: 'monospace', fontSize: 12, height: 1.35),
            ),
          ),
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
                    const Expanded(
                      child: Text(
                        'Printer Bluetooth',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Muat ulang printer',
                      onPressed: _loadingDevices ? null : _loadDevices,
                      icon: _loadingDevices
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh),
                    ),
                  ],
                ),
                DropdownButtonFormField<String>(
                  initialValue: _devices.any((d) => d.macAddress == _selectedMac)
                      ? _selectedMac
                      : null,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    labelText: 'Pilih Printer Terpasang',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final device in _devices)
                      DropdownMenuItem(
                        value: device.macAddress,
                        child: Text(
                          '${device.name} (${device.macAddress})',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _selectedMac = value),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _printing ? null : _print,
                    icon: _printing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.print_outlined),
                    label: Text(_printing ? 'Mencetak...' : 'Cetak Nota 58 mm'),
                  ),
                ),
                if (_message != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      _message!,
                      style: TextStyle(
                        color: _message!.contains('berhasil')
                            ? AppTokens.success
                            : AppTokens.danger,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
