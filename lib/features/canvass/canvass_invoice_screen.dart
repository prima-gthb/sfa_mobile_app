import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/config_providers.dart';
import '../../core/models/outlet.dart';
import '../../core/models/stock.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../outlets/outlet_providers.dart';
import '../sync/sync_controller.dart';
import 'canvass_providers.dart';

class _CartLine {
  _CartLine({required this.item})
      : qty = 1,
        controller = TextEditingController(text: formatQty(1));

  final StockItem item;
  double qty;
  final TextEditingController controller;

  double get rate => item.price?.rate ?? 0;
  double get subtotal => rate * qty;

  void dispose() => controller.dispose();
}

class CanvassInvoiceScreen extends ConsumerStatefulWidget {
  const CanvassInvoiceScreen({super.key});

  @override
  ConsumerState<CanvassInvoiceScreen> createState() => _CanvassInvoiceScreenState();
}

class _CanvassInvoiceScreenState extends ConsumerState<CanvassInvoiceScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  String _search = '';
  Outlet? _customer;
  final List<_CartLine> _lines = [];
  String _paymentType = 'Credit';
  bool _submitting = false;

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () {
      if (mounted) setState(() => _search = value.trim());
    });
  }

  Future<void> _addItem(String? sessionWarehouse) async {
    if (_customer == null || sessionWarehouse == null) return;
    final query = {
      'pick': '1',
      'customer': _customer!.name,
      'name': _customer!.customerName,
      'warehouse': sessionWarehouse,
    };
    final picked = await context.push<StockItem>(
      Uri(path: '/stock', queryParameters: query).toString(),
    );
    if (picked == null || !mounted) return;
    if (picked.disabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item nonaktif tidak dapat ditambahkan.')),
      );
      return;
    }
    setState(() {
      _lines.add(_CartLine(item: picked));
    });
  }

  Future<void> _submit(String sessionName) async {
    if (_submitting || _customer == null || _lines.isEmpty) return;
    for (final line in _lines) {
      if (line.qty <= 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Qty item harus lebih dari 0.')),
        );
        return;
      }
    }
    setState(() => _submitting = true);
    final payload = {
      'uuid': const Uuid().v4(),
      'customer': _customer!.name,
      'session': sessionName,
      'payment_type': _paymentType,
      'items': [
        for (final line in _lines)
          {
            'item_code': line.item.itemCode,
            'qty': line.qty,
            'uom': line.item.displayUom,
          },
      ],
      'client_created_at': DateTime.now().toIso8601String(),
    };
    try {
      final config = ref.read(sfaConfigProvider);
      String? deviceId;
      try {
        deviceId = await ref.read(deviceIdProvider.future);
      } catch (_) {}
      final outcome = await ref.read(canvassRepositoryProvider).createInvoice(
            payload,
            maxRetries: config.maxSyncRetries,
            deviceId: deviceId,
          );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      if (!mounted) return;
      if (outcome.isSuccess && outcome.invoice != null) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassVehicleStockProvider);
        ref.invalidate(canvassHistoryProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.status == 'exists'
                  ? 'Invoice ${outcome.invoice!.name} sudah ada di server.'
                  : 'Invoice ${outcome.invoice!.name} tersimpan.',
            ),
          ),
        );
        context.pushReplacement('/receipt/${outcome.invoice!.name}');
      } else if (outcome.status == 'pending') {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassHistoryProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.message ??
                  'Invoice canvass tersimpan offline dan akan disinkronkan.',
            ),
          ),
        );
        context.pop(true);
      } else if (outcome.isReview) {
        ref.invalidate(canvassCurrentProvider);
        ref.invalidate(canvassHistoryProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.message ??
                  'Nota canvass ditolak server dan ditandai Perlu Review untuk supervisor.',
            ),
          ),
        );
        context.pop(true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              outcome.message ?? 'Gagal membuat invoice canvass (${outcome.status}).',
            ),
          ),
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
    final sessionAsync = ref.watch(canvassCurrentProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Invoice Canvass')),
      body: sessionAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorView(
          message: e.toString(),
          onRetry: () => ref.invalidate(canvassCurrentProvider),
        ),
        data: (session) {
          if (session == null) {
            return const ErrorView(
              message: 'Tidak ada sesi canvass Open. Buka sesi terlebih dahulu.',
            );
          }
          final warehouse = session.vehicleWarehouse;
          if (_customer == null) {
            final outletsAsync = ref.watch(outletsQueryProvider(_search));
            return Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: TextField(
                    controller: _searchController,
                    onChanged: _onSearchChanged,
                    decoration: const InputDecoration(
                      hintText: 'Cari outlet untuk invoice canvass',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                Expanded(
                  child: outletsAsync.when(
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, _) => ErrorView(
                      message: e.toString(),
                      onRetry: () => ref.invalidate(outletsQueryProvider),
                    ),
                    data: (result) {
                      if (result.outlets.isEmpty) {
                        return const Center(child: Text('Outlet tidak ditemukan.'));
                      }
                      return ListView(
                        children: [
                          for (final outlet in result.outlets)
                            Card(
                              margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              child: ListTile(
                                title: Text(outlet.customerName),
                                subtitle: Text(
                                  [
                                    outlet.name,
                                    if (outlet.territory != null) outlet.territory!,
                                    if (outlet.mobileNo != null) outlet.mobileNo!,
                                  ].join(' • '),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => setState(() => _customer = outlet),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          }
          final estimatedTotal = _lines.fold<double>(0, (sum, line) => sum + line.subtotal);
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Card(
                  child: ListTile(
                    title: Text(_customer!.customerName),
                    subtitle: Text('${_customer!.name} • ${warehouse ?? '-'}'),
                    trailing: TextButton(
                      onPressed: () => setState(() => _customer = null),
                      child: const Text('Ubah'),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Jenis Pembayaran',
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<String>(
                          segments: const [
                            ButtonSegment(
                              value: 'Credit',
                              label: Text('Kredit'),
                              icon: Icon(Icons.receipt_long_outlined),
                            ),
                            ButtonSegment(
                              value: 'Cash',
                              label: Text('Tunai'),
                              icon: Icon(Icons.payments_outlined),
                            ),
                          ],
                          selected: {_paymentType},
                          onSelectionChanged: (selected) =>
                              setState(() => _paymentType = selected.first),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _paymentType == 'Cash'
                              ? 'Tunai wajib lunas dengan Payment Entry tunai submitted sebelum sesi ditutup.'
                              : 'Kredit mengikuti limit piutang, jatuh tempo, dan deteksi pisah nota outlet.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Item (${_lines.length})',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: () => _addItem(warehouse),
                      icon: const Icon(Icons.add_shopping_cart_outlined),
                      label: const Text('Tambah Item'),
                    ),
                  ],
                ),
              ),
              if (_lines.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('Belum ada item. Tambahkan item dari gudang kendaraan.'),
                ),
              for (var i = 0; i < _lines.length; i++) _lineCard(i),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(child: Text('DPP (estimasi)')),
                            Text(formatMoney(estimatedTotal, currency: 'IDR')),
                          ],
                        ),
                        const SizedBox(height: 4),
                        const Row(
                          children: [
                            Expanded(child: Text('PPN')),
                            Text('Dihitung server'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Expanded(child: Text('Estimasi Total')),
                            Text(
                              formatMoney(estimatedTotal, currency: 'IDR'),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: FilledButton.icon(
                  onPressed: _submitting || _lines.isEmpty
                      ? null
                      : () => _submit(session.name),
                  icon: _submitting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Text(_submitting ? 'Menyimpan...' : 'Buat Invoice Canvass'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _lineCard(int index) {
    final line = _lines[index];
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    line.item.itemName,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    setState(() {
                      _lines.removeAt(index).dispose();
                    });
                  },
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
            Text(line.item.itemCode, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: line.controller,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: 'Qty ${line.item.displayUom}',
                      isDense: true,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (value) {
                      final parsed = double.tryParse(value.replaceAll(',', '.'));
                      if (parsed != null && parsed > 0) {
                        setState(() => line.qty = parsed);
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatMoney(line.rate, currency: 'IDR'),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      formatMoney(line.subtotal, currency: 'IDR'),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
            if (line.item.promo.hasPromo)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  'Promo diterapkan server saat invoice dibuat.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
