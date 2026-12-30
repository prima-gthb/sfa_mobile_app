import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';

import '../../core/config_providers.dart';
import '../../core/models/credit.dart';
import '../../core/models/sales_order.dart';
import '../../core/models/stock.dart';
import '../../core/network/api_exception.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../stock/stock_repository.dart';
import '../sync/sync_controller.dart';
import 'order_providers.dart';
import 'order_repository.dart';

class _CartLine {
  _CartLine({
    required this.id,
    required this.item,
    this.qty = 1,
    String? uom,
  })  : uom = (uom == null || uom.isEmpty) ? item.displayUom : uom,
        controller = TextEditingController(text: formatQty(qty));

  final String id;
  StockItem item;
  double qty;
  String uom;
  final TextEditingController controller;

  double get rate => item.price?.rate ?? 0;
  double get subtotal => rate * qty;
  String? get currency => item.price?.currency;

  void dispose() => controller.dispose();
}

class OrderCreateScreen extends ConsumerStatefulWidget {
  const OrderCreateScreen({
    super.key,
    required this.customer,
    this.customerName,
    this.visitName,
  });

  final String customer;
  final String? customerName;
  final String? visitName;

  @override
  ConsumerState<OrderCreateScreen> createState() => _OrderCreateScreenState();
}

class _OrderCreateScreenState extends ConsumerState<OrderCreateScreen> {
  final _uuid = const Uuid().v4();
  final List<_CartLine> _lines = [];
  final Map<String, Timer?> _qtyTimers = {};
  int _lineSeq = 0;
  bool _submitting = false;

  @override
  void dispose() {
    for (final timer in _qtyTimers.values) {
      timer?.cancel();
    }
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _addItem() async {
    final picked = await context.push<StockItem>(
      '/stock?customer=${Uri.encodeQueryComponent(widget.customer)}'
      '&name=${Uri.encodeQueryComponent(widget.customerName ?? '')}'
      '&pick=1',
    );
    if (picked == null || !mounted) return;
    if (picked.disabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Item nonaktif tidak dapat ditambahkan.')),
      );
      return;
    }
    final existingIndex = _lines.indexWhere(
      (line) => line.item.itemCode == picked.itemCode && line.uom == picked.displayUom,
    );
    setState(() {
      if (existingIndex >= 0) {
        final line = _lines[existingIndex];
        _setQty(line, line.qty + 1);
      } else {
        _lineSeq += 1;
        _lines.add(
          _CartLine(id: 'line-$_lineSeq', item: picked, qty: 1, uom: picked.displayUom),
        );
      }
    });
  }

  void _removeLine(_CartLine line) {
    _qtyTimers[line.id]?.cancel();
    setState(() => _lines.remove(line));
    line.dispose();
  }

  void _setQty(_CartLine line, double qty) {
    final value = qty < 1 ? 1.0 : qty;
    line.qty = value;
    if (line.controller.text != formatQty(value)) {
      line.controller.text = formatQty(value);
    }
    _scheduleRefresh(line);
  }

  void _onQtyChanged(_CartLine line, String text) {
    final parsed = double.tryParse(text.replaceAll(',', '.'));
    if (parsed == null || parsed <= 0) return;
    line.qty = parsed;
    _scheduleRefresh(line);
  }

  void _scheduleRefresh(_CartLine line) {
    _qtyTimers[line.id]?.cancel();
    _qtyTimers[line.id] = Timer(const Duration(milliseconds: 450), () {
      _refreshLine(line);
    });
    setState(() {});
  }

  Future<void> _refreshLine(_CartLine line) async {
    try {
      final updated = await ref.read(stockRepositoryProvider).itemDetail(
            line.item.itemCode,
            customer: widget.customer,
            qty: line.qty,
            uom: line.uom,
            activeOnly: !line.item.disabled,
          );
      if (!mounted) return;
      setState(() {
        line.item = updated;
        if (updated.displayUom.isNotEmpty && updated.price?.uom != null) {
          line.uom = updated.price!.uom!;
        }
      });
    } catch (_) {
      // Estimasi tetap memakai harga terakhir yang tersedia.
    }
  }

  void _onUomChanged(_CartLine line, String uom) {
    setState(() {
      line.uom = uom;
    });
    _refreshLine(line);
  }

  double get _estimatedTotal =>
      _lines.fold<double>(0, (sum, line) => sum + line.subtotal);

  String? get _currency {
    for (final line in _lines) {
      if (line.currency != null && line.currency!.isNotEmpty) return line.currency;
    }
    return null;
  }

  Future<void> _saveDraft() async {
    if (_lines.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tambahkan minimal satu item.')),
      );
      return;
    }
    setState(() => _submitting = true);
    try {
      final config = ref.read(sfaConfigProvider);
      String? deviceId;
      try {
        deviceId = await ref.read(deviceIdProvider.future);
      } catch (_) {}
      final payload = <String, dynamic>{
        'uuid': _uuid,
        'customer': widget.customer,
        'client_created_at': DateTime.now().toUtc().toIso8601String(),
        'items': [
          for (final line in _lines)
            {
              'item_code': line.item.itemCode,
              'qty': line.qty,
              'uom': line.uom,
            },
        ],
        if (widget.visitName != null && widget.visitName!.isNotEmpty)
          'store_visit': widget.visitName,
      };
      final outcome = await ref.read(orderRepositoryProvider).saveDraft(
            payload,
            maxRetries: config.maxSyncRetries,
            deviceId: deviceId,
          );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      if (!mounted) return;
      await _handleOutcome(outcome);
    } on ApiException catch (e) {
      if (mounted) _showErrorDialog('Gagal Menyimpan Draft', e.message);
    } catch (e) {
      if (mounted) _showErrorDialog('Gagal Menyimpan Draft', e.toString());
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Future<void> _handleOutcome(OrderSaveOutcome outcome) async {
    if (outcome.isSynced) {
      final result = outcome.orderResult;
      final order = result?.order;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          title: Text(
            (result?.warnings.isNotEmpty ?? false)
                ? 'Draft Tersimpan dengan Peringatan'
                : 'Draft Sales Order Tersimpan',
          ),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (order != null) ...[
                  Text('Nomor: ${order.name}', style: const TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Status: ${order.status ?? '-'} • ${order.workflowState ?? '-'}'),
                  Text(
                    'Total: ${formatMoney(order.displayTotal, currency: order.currency)}',
                  ),
                  const SizedBox(height: 8),
                ],
                for (final warning in result?.warnings ?? const <OrderWarning>[])
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          warning.isCredit ? Icons.account_balance_wallet_outlined : Icons.warning_amber_rounded,
                          size: 18,
                          color: Colors.orange.shade800,
                        ),
                        const SizedBox(width: 6),
                        Expanded(child: Text(warning.message)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(order != null ? 'Lihat Order' : 'OK'),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (order != null) {
        context.pushReplacement('/order/${Uri.encodeComponent(order.name)}');
      } else {
        context.pop();
      }
      return;
    }
    if (outcome.isConflict) {
      final serverOrder = outcome.orderResult?.order;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Konflik Data'),
          content: Text(
            '${outcome.message ?? 'Data di server berbeda dengan draft lokal.'}'
            '${serverOrder != null ? '\n\nOrder server: ${serverOrder.name} (${formatMoney(serverOrder.displayTotal, currency: serverOrder.currency)})' : ''}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Tutup'),
            ),
            if (serverOrder != null)
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: const Text('Lihat Order Server'),
              ),
          ],
        ),
      );
      if (!mounted) return;
      if (serverOrder != null) {
        context.pushReplacement('/order/${Uri.encodeComponent(serverOrder.name)}');
      } else {
        context.pop();
      }
      return;
    }
    if (outcome.isFailed) {
      _showErrorDialog(
        'Gagal Menyimpan Draft',
        outcome.message ?? 'Server menolak draft order.',
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Draft Tersimpan Offline'),
        content: Text(
          outcome.message ??
              'Draft tersimpan di perangkat dan akan disinkronkan otomatis saat online.',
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
    context.pop();
  }

  void _showErrorDialog(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final creditAsync = ref.watch(creditStatusProvider(widget.customer));
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Draft Sales Order'),
            if (widget.customerName != null)
              Text(widget.customerName!, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 120),
        children: [
          creditAsync.when(
            loading: () => const SizedBox.shrink(),
            error: (_, _) => const SizedBox.shrink(),
            data: (credit) => _CreditSummaryCard(credit: credit),
          ),
          if (widget.visitName != null && widget.visitName!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: Text(
                'Terkait kunjungan: ${widget.visitName}',
                style: theme.textTheme.bodySmall,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Item Order',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
                FilledButton.tonalIcon(
                  onPressed: _addItem,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah Item'),
                ),
              ],
            ),
          ),
          if (_lines.isEmpty)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(
                child: Text(
                  'Belum ada item.\nTambahkan dari daftar stok (harga & promo dihitung server).',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          for (final line in _lines)
            Card(
              key: ValueKey(line.id),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                line.item.itemName,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                line.item.itemCode,
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus item',
                          onPressed: () => _removeLine(line),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('uom-${line.id}-${line.uom}'),
                            initialValue: line.uom,
                            decoration: const InputDecoration(labelText: 'Satuan'),
                            items: [
                              for (final uom in line.item.uoms.isNotEmpty
                                  ? line.item.uoms
                                  : [ItemUomInfo(uom: line.uom, conversionFactor: 1)])
                                if (uom.uom.isNotEmpty)
                                  DropdownMenuItem(
                                    value: uom.uom,
                                    child: Text('${uom.uom} (x${formatQty(uom.conversionFactor)})'),
                                  ),
                            ],
                            onChanged: (value) {
                              if (value != null) _onUomChanged(line, value);
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextFormField(
                            controller: line.controller,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            textAlign: TextAlign.center,
                            decoration: InputDecoration(
                              labelText: 'Qty',
                              suffixIcon: IconButton(
                                icon: const Icon(Icons.add_circle_outline),
                                onPressed: () => _setQty(line, line.qty + 1),
                              ),
                              prefixIcon: IconButton(
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: line.qty <= 1
                                    ? null
                                    : () => _setQty(line, line.qty - 1),
                              ),
                            ),
                            onChanged: (value) => _onQtyChanged(line, value),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            line.item.price == null
                                ? 'Harga belum tersedia'
                                : 'Harga ${formatMoney(line.rate, currency: line.currency)}'
                                    '${line.item.price!.hasDiscount ? ' (diskon ${formatPercent(line.item.price!.discountPercentage)})' : ''}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ),
                        Text(
                          formatMoney(line.subtotal, currency: line.currency),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Estimasi Total'),
                          Text(
                            'Dihitung ulang server saat sinkron',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMoney(_estimatedTotal, currency: _currency),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: FilledButton.icon(
            key: const Key('saveOrderDraftButton'),
            onPressed: _submitting ? null : _saveDraft,
            icon: _submitting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save_outlined),
            label: Text(_submitting ? 'Menyimpan draft...' : 'Simpan Draft'),
          ),
        ),
      ),
    );
  }
}

class _CreditSummaryCard extends StatelessWidget {
  const _CreditSummaryCard({required this.credit});

  final CreditStatus credit;

  @override
  Widget build(BuildContext context) {
    if (!credit.hasLimit && credit.outstanding <= 0) return const SizedBox.shrink();
    final theme = Theme.of(context);
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.account_balance_wallet_outlined,
          color: credit.exceeded ? Colors.red : theme.colorScheme.primary,
        ),
        title: const Text('Limit Piutang'),
        subtitle: Text(
          [
            if (credit.hasLimit) 'Limit ${formatMoney(credit.creditLimit)}',
            'Piutang ${formatMoney(credit.outstanding)}',
            if (credit.remaining != null) 'Sisa ${formatMoney(credit.remaining)}',
            if (credit.exceeded)
              credit.isBlockAction
                  ? 'Terlampaui — server akan memblokir order ini.'
                  : 'Terlampaui — order tetap bisa dibuat dengan peringatan.',
          ].join(' • '),
          style: TextStyle(
            color: credit.exceeded ? Colors.red.shade700 : null,
            fontSize: 12,
          ),
        ),
        trailing: credit.exceeded
            ? const StatusChip(label: 'Terlampaui', color: Colors.red)
            : null,
      ),
    );
  }
}
