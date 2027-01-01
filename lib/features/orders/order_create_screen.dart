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
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/form_controls.dart';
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
    this.editName,
    this.initialOrder,
  });

  final String customer;
  final String? customerName;
  final String? visitName;
  final String? editName;
  final SalesOrder? initialOrder;

  @override
  ConsumerState<OrderCreateScreen> createState() => _OrderCreateScreenState();
}

class _OrderCreateScreenState extends ConsumerState<OrderCreateScreen> {
  final _uuid = const Uuid().v4();
  final _noteController = TextEditingController();
  final List<_CartLine> _lines = [];
  final Map<String, Timer?> _qtyTimers = {};
  int _lineSeq = 0;
  bool _submitting = false;
  DateTime? _deliveryDate;

  bool get _isEdit => widget.editName != null && widget.editName!.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialOrder;
    _deliveryDate = initial?.deliveryDate ?? DateTime.now().add(const Duration(days: 1));
    if (initial != null) {
      _loadInitialOrder(initial);
    }
  }

  void _loadInitialOrder(SalesOrder order) {
    for (final item in order.items) {
      if (item.isFreeItem) continue;
      final uom = item.uom ?? item.stockUom ?? '';
      final conversion = item.conversionFactor > 0 ? item.conversionFactor : 1.0;
      final stock = StockItem(
        itemCode: item.itemCode,
        itemName: item.itemName ?? item.itemCode,
        stockUom: item.stockUom ?? uom,
        salesUom: uom,
        uoms: uom.isEmpty
            ? const []
            : [ItemUomInfo(uom: uom, conversionFactor: conversion)],
        warehouse: item.warehouse,
        price: PriceInfo(
          rate: item.rate,
          priceListRate: item.priceListRate,
          discountPercentage: item.discountPercentage,
          discountAmount: item.discountAmount,
          uom: uom,
          conversionFactor: conversion,
          currency: order.currency,
        ),
      );
      _lineSeq += 1;
      _lines.add(_CartLine(id: 'line-$_lineSeq', item: stock, qty: item.qty, uom: uom));
    }
  }

  @override
  void dispose() {
    _noteController.dispose();
    for (final timer in _qtyTimers.values) {
      timer?.cancel();
    }
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  Future<void> _pickDeliveryDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _deliveryDate ?? now.add(const Duration(days: 1)),
      firstDate: DateTime(now.year - 1),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (picked != null && mounted) setState(() => _deliveryDate = picked);
  }

  String? _dateParam(DateTime? date) => date == null
      ? null
      : '${date.year.toString().padLeft(4, '0')}-'
          '${date.month.toString().padLeft(2, '0')}-'
          '${date.day.toString().padLeft(2, '0')}';

  String _serverTimestamp(DateTime value) {
    final micros = value.microsecond.toString().padLeft(6, '0');
    return '${_dateParam(value)} '
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}:'
        '${value.second.toString().padLeft(2, '0')}.$micros';
  }

  SalesOrder _buildLocalOrder() {
    return SalesOrder(
      name: _isEdit ? widget.editName! : _uuid,
      customer: widget.customer,
      customerName: widget.customerName,
      transactionDate: DateTime.now(),
      deliveryDate: _deliveryDate,
      status: 'Estimasi',
      workflowState: 'Offline',
      docstatus: 0,
      currency: _currency,
      customSfaUuid: _uuid,
      customSfaStoreVisit: widget.visitName,
      netTotal: _estimatedTotal,
      grandTotal: _estimatedTotal,
      items: [
        for (final line in _lines)
          SalesOrderItem(
            itemCode: line.item.itemCode,
            itemName: line.item.itemName,
            qty: line.qty,
            uom: line.uom,
            rate: line.rate,
            amount: line.subtotal,
          ),
      ],
    );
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

  void _onQtyChanged(_CartLine line, double qty) {
    if (qty <= 0) return;
    line.qty = qty;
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
      final itemsPayload = [
        for (final line in _lines)
          {
            'item_code': line.item.itemCode,
            'qty': line.qty,
            'uom': line.uom,
          },
      ];
      final note = _noteController.text.trim();
      final payload = _isEdit
          ? <String, dynamic>{
              'name': widget.editName,
              if (widget.initialOrder?.modified != null)
                'modified': _serverTimestamp(widget.initialOrder!.modified!),
              'delivery_date': ?_dateParam(_deliveryDate),
              'items': itemsPayload,
              if (note.isNotEmpty) 'comment': note,
            }
          : <String, dynamic>{
              'uuid': _uuid,
              'customer': widget.customer,
              'client_created_at': DateTime.now().toUtc().toIso8601String(),
              'delivery_date': ?_dateParam(_deliveryDate),
              'items': itemsPayload,
              if (widget.visitName != null && widget.visitName!.isNotEmpty)
                'store_visit': widget.visitName,
              if (note.isNotEmpty) 'comment': note,
            };
      final repo = ref.read(orderRepositoryProvider);
      final outcome = _isEdit
          ? await repo.updateDraft(
              payload,
              maxRetries: config.maxSyncRetries,
              deviceId: deviceId,
            )
          : await repo.saveDraft(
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
                  Text('DPP: ${formatMoney(order.netTotal, currency: order.currency)}'),
                  Text(
                    'PPN: ${formatMoney(order.totalTaxesAndCharges, currency: order.currency)}',
                  ),
                  Text(
                    'Total: ${formatMoney(order.displayTotal, currency: order.currency)}',
                  ),
                  if (order.requiresEscalation) ...[
                    const SizedBox(height: 4),
                    const Text(
                      'Order memerlukan persetujuan eskalasi Sales Manager.',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ],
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
                          color: AppTokens.warning,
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
    final localOrder = _buildLocalOrder();
    final printReceipt = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Draft Tersimpan Offline'),
        content: Text(
          outcome.message ??
              'Draft tersimpan di perangkat dan akan disinkronkan otomatis saat online.',
        ),
        actions: [
          TextButton(
            key: const Key('offlineOrderPrintButton'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cetak 58 mm'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (printReceipt == true) {
      context.push(
        '/order-receipt/${Uri.encodeComponent(_uuid)}?offline=1',
        extra: localOrder,
      );
      return;
    }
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
            Text(_isEdit ? 'Ubah Draft Sales Order' : 'Draft Sales Order'),
            if (widget.customerName != null)
              Text(widget.customerName!, style: theme.textTheme.bodySmall),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tanggal Kirim',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      key: const Key('orderDeliveryDateButton'),
                      onPressed: _pickDeliveryDate,
                      icon: const Icon(Icons.event_outlined),
                      label: Text(
                        _deliveryDate == null
                            ? 'Pilih tanggal kirim'
                            : formatDate(_deliveryDate),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('orderNoteField'),
                      controller: _noteController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Catatan (opsional)',
                        helperText: 'Disimpan sebagai komentar pada Sales Order',
                        prefixIcon: Icon(Icons.notes_outlined),
                      ),
                    ),
                  ],
                ),
              ),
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
                    DropdownButtonFormField<String>(
                      key: ValueKey('uom-${line.id}-${line.uom}'),
                      initialValue: line.uom,
                      isExpanded: true,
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
                    const SizedBox(height: 8),
                    QtyStepper(
                      controller: line.controller,
                      label: 'Qty',
                      min: 1,
                      textFieldKey: ValueKey('qty-${line.id}'),
                      onChanged: (qty) => _onQtyChanged(line, qty),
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
        ],
      ),
      bottomNavigationBar: BottomActionBar(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${_lines.length} item',
                        style: theme.textTheme.bodyMedium,
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'DPP (estimasi): ${formatMoney(_estimatedTotal, currency: _currency)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          'PPN: dihitung server',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Estimasi Total'),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatMoney(_estimatedTotal, currency: _currency),
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppTokens.primaryDark,
                          ),
                        ),
                      ),
                      Text(
                        'Dihitung ulang server saat sinkron',
                        textAlign: TextAlign.end,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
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
                label: Text(
                  _submitting
                      ? (_isEdit ? 'Menyimpan perubahan...' : 'Menyimpan draft...')
                      : (_isEdit ? 'Simpan Perubahan' : 'Simpan Draft'),
                ),
              ),
            ),
          ],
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
    return Card(
      child: ListTile(
        leading: Icon(
          Icons.account_balance_wallet_outlined,
          color: credit.exceeded ? AppTokens.danger : AppTokens.primary,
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
            color: credit.exceeded ? AppTokens.danger : null,
            fontSize: 12,
          ),
        ),
        trailing: credit.exceeded
            ? const StatusChip(label: 'Terlampaui', tone: AppStatusTone.danger)
            : null,
      ),
    );
  }
}
