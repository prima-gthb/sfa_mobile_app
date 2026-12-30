import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../auth/auth_controller.dart';
import '../../core/models/canvass.dart';
import '../../core/models/stock.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_controls.dart';
import 'canvass_providers.dart';

class _StockLine {
  _StockLine({required this.item})
      : controller = TextEditingController(text: '1');

  final StockItem item;
  final TextEditingController controller;

  void dispose() => controller.dispose();
}

class CanvassStockScreen extends ConsumerStatefulWidget {
  const CanvassStockScreen({super.key});

  @override
  ConsumerState<CanvassStockScreen> createState() => _CanvassStockScreenState();
}

class _CanvassStockScreenState extends ConsumerState<CanvassStockScreen> {
  String _mode = 'Load';
  String? _sessionName;
  String? _warehouse;
  final List<_StockLine> _lines = [];
  bool _submitting = false;

  @override
  void dispose() {
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _addItem(String? pickWarehouse, String? warehouseName) async {
    if (pickWarehouse == null || pickWarehouse.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih gudang terlebih dahulu.')),
      );
      return;
    }
    final query = {
      'pick': '1',
      'warehouse': pickWarehouse,
      'name': ?warehouseName,
    };
    final picked = await context.push<StockItem>(
      Uri(path: '/stock', queryParameters: query).toString(),
    );
    if (picked == null || !mounted) return;
    setState(() => _lines.add(_StockLine(item: picked)));
  }

  Future<void> _submit(CanvassSession session) async {
    if (_submitting || _lines.isEmpty) return;
    final items = <Map<String, dynamic>>[];
    for (final line in _lines) {
      final qty = double.tryParse(line.controller.text.trim().replaceAll(',', '.'));
      if (qty == null || qty <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Qty item harus lebih dari 0.')),
        );
        return;
      }
      items.add({
        'item_code': line.item.itemCode,
        'qty': qty,
        if (line.item.displayUom.isNotEmpty) 'uom': line.item.displayUom,
      });
    }
    setState(() => _submitting = true);
    try {
      final payload = {
        'uuid': const Uuid().v4(),
        'session': session.name,
        if (_mode == 'Load')
          'from_warehouse': _warehouse
        else
          'to_warehouse': _warehouse,
        'items': items,
      };
      final repo = ref.read(canvassRepositoryProvider);
      final outcome = _mode == 'Load'
          ? await repo.stockLoad(payload)
          : await repo.stockReturn(payload);
      if (!mounted) return;
      if (outcome.isSuccess) {
        ref.invalidate(canvassSessionListProvider);
        ref.invalidate(canvassSessionDetailProvider(session.name));
        ref.invalidate(canvassVehicleStockProvider);
        ref.invalidate(canvassCurrentProvider);
        for (final line in _lines) {
          line.dispose();
        }
        _lines.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.status == 'exists'
                  ? 'Stock Entry ${outcome.stockEntry?.name ?? ''} sudah ada.'
                  : 'Stock Entry ${outcome.stockEntry?.name ?? ''} tersimpan.',
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(outcome.message ?? 'Gagal memproses stok canvass.')),
        );
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(authControllerProvider).profile;
    if (!(profile?.isStockUser ?? false)) {
      return Scaffold(
        appBar: AppBar(title: const Text('Muat / Retur Stok Canvass')),
        body: const ErrorView(
          message: 'Menu ini hanya tersedia untuk role Stock User.',
        ),
      );
    }
    final sessionsAsync = ref.watch(canvassSessionListProvider(''));
    final warehousesAsync = ref.watch(canvassWarehousesProvider);
    final allWarehouses = warehousesAsync.asData?.value.warehouses ?? const <CanvassVehicleWarehouse>[];
    final nonVehicle = allWarehouses.where((w) => !w.isVehicle).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Muat / Retur Stok Canvass')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(canvassSessionListProvider);
          ref.invalidate(canvassWarehousesProvider);
        },
        child: ListView(
          padding: const EdgeInsets.all(12),
          children: [
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Load', label: Text('Muat Stok'), icon: Icon(Icons.login)),
                ButtonSegment(value: 'Return', label: Text('Retur Stok'), icon: Icon(Icons.logout)),
              ],
              selected: {_mode},
              onSelectionChanged: (value) => setState(() {
                _mode = value.first;
                _sessionName = null;
                _warehouse = null;
                for (final line in _lines) {
                  line.dispose();
                }
                _lines.clear();
              }),
            ),
            const SizedBox(height: 12),
            sessionsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => ErrorView(
                message: e.toString(),
                onRetry: () => ref.invalidate(canvassSessionListProvider),
              ),
              data: (sessions) {
                final eligible = sessions
                    .where((s) => _mode == 'Load' ? s.isOpen : s.isClosed)
                    .toList();
                final selected = eligible.where((s) => s.name == _sessionName).firstOrNull;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    DropdownButtonFormField<String>(
                      initialValue: selected?.name,
                      decoration: InputDecoration(
                        labelText: _mode == 'Load'
                            ? 'Sesi Open (tujuan: gudang kendaraan)'
                            : 'Sesi Closed (asal: gudang kendaraan)',
                        border: const OutlineInputBorder(),
                      ),
                      items: [
                        for (final session in eligible)
                          DropdownMenuItem(
                            value: session.name,
                            child: Text(
                              '${session.name} • ${session.vehicleWarehouseName ?? session.vehicleWarehouse ?? '-'}',
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() {
                        _sessionName = value;
                        _warehouse = null;
                      }),
                    ),
                    if (eligible.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          _mode == 'Load'
                              ? 'Tidak ada sesi Open yang dapat dimuat stok.'
                              : 'Tidak ada sesi Closed yang siap diretur stoknya.',
                        ),
                      ),
                    const SizedBox(height: 12),
                    if (selected != null) ...[
                      DropdownButtonFormField<String>(
                        initialValue: nonVehicle.any((w) => w.name == _warehouse)
                            ? _warehouse
                            : null,
                        decoration: InputDecoration(
                          labelText: _mode == 'Load'
                              ? 'Gudang Asal (utama)'
                              : 'Gudang Tujuan (utama)',
                          border: const OutlineInputBorder(),
                        ),
                        items: [
                          for (final warehouse in nonVehicle)
                            DropdownMenuItem(
                              value: warehouse.name,
                              child: Text(warehouse.warehouseName ?? warehouse.name),
                            ),
                        ],
                        onChanged: (value) => setState(() => _warehouse = value),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _mode == 'Load'
                            ? 'Tujuan: ${selected.vehicleWarehouseName ?? selected.vehicleWarehouse}'
                            : 'Asal: ${selected.vehicleWarehouseName ?? selected.vehicleWarehouse}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Item (${_lines.length})',
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: _warehouse == null
                                ? null
                                : () => _addItem(
                                      _mode == 'Load'
                                          ? _warehouse
                                          : selected.vehicleWarehouse,
                                      _mode == 'Load' ? 'Gudang asal' : 'Gudang kendaraan',
                                    ),
                            icon: const Icon(Icons.add),
                            label: const Text('Tambah Item'),
                          ),
                        ],
                      ),
                      for (var i = 0; i < _lines.length; i++)
                        Card(
                          margin: const EdgeInsets.only(top: 8),
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _lines[i].item.itemName,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          Text(
                                            '${_lines[i].item.itemCode} • '
                                            '${formatQty(_lines[i].item.availableQty)} '
                                            '${_lines[i].item.displayUom} tersedia',
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      tooltip: 'Hapus item',
                                      onPressed: () => setState(() {
                                        _lines.removeAt(i).dispose();
                                      }),
                                      icon: const Icon(Icons.delete_outline),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                QtyStepper(
                                  controller: _lines[i].controller,
                                  min: 0,
                                  label: 'Qty',
                                  textFieldKey: ValueKey('stock-qty-$i'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: _submitting ||
                                _warehouse == null ||
                                _lines.isEmpty
                            ? null
                            : () => _submit(selected),
                        icon: _submitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(_mode == 'Load' ? Icons.login : Icons.logout),
                        label: Text(
                          _submitting
                              ? 'Memproses...'
                              : (_mode == 'Load' ? 'Simpan Muat Stok' : 'Simpan Retur Stok'),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
