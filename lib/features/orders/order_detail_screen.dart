import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/sales_order.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'order_pdf_service.dart';
import 'order_providers.dart';
import 'order_repository.dart';

class OrderDetailScreen extends ConsumerWidget {
  const OrderDetailScreen({super.key, required this.name});

  final String name;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(orderDetailProvider(name));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Sales Order'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(orderDetailProvider(name)),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(orderDetailProvider(name)),
        ),
        data: (outcome) => _OrderDetailContent(name: name, outcome: outcome),
      ),
    );
  }
}

class _OrderDetailContent extends ConsumerStatefulWidget {
  const _OrderDetailContent({required this.name, required this.outcome});

  final String name;
  final OrderDetailOutcome outcome;

  @override
  ConsumerState<_OrderDetailContent> createState() => _OrderDetailContentState();
}

class _OrderDetailContentState extends ConsumerState<_OrderDetailContent> {
  String? _busyAction;
  bool _sharingPdf = false;

  Future<void> _runWorkflow(OrderWorkflowAction action) async {
    final label = action.action;
    final confirm = await showConfirmationDialog(
      context,
      title: switch (label) {
        'Ajukan' => 'Ajukan Order?',
        'Setujui' => 'Setujui Order?',
        'Tolak' => 'Tolak Order?',
        'Perbaiki' => 'Kembalikan ke Draft?',
        _ => '$label Order?',
      },
      message: switch (label) {
        'Ajukan' => 'Order akan dikirim ke Sales Manager untuk disetujui.',
        'Setujui' => 'Order akan disetujui dan disubmit.',
        'Tolak' => 'Order ditolak dan dapat diperbaiki oleh salesman.',
        'Perbaiki' => 'Order dapat diubah kembali sebagai draft.',
        _ => 'Terapkan aksi $label pada order ini?',
      },
      confirmLabel: label,
      confirmKey: const Key('orderWorkflowConfirmButton'),
    );
    if (!confirm || !mounted) return;
    setState(() => _busyAction = label);
    try {
      await ref
          .read(orderRepositoryProvider)
          .workflowAction(name: widget.name, action: label);
      if (!mounted) return;
      ref.invalidate(orderDetailProvider(widget.name));
      ref.invalidate(ordersProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(switch (label) {
            'Ajukan' => 'Order diajukan ke Sales Manager.',
            'Setujui' => 'Order disetujui dan tersubmit.',
            'Tolak' => 'Order ditolak.',
            'Perbaiki' => 'Order dikembalikan ke Draft.',
            _ => 'Aksi $label berhasil.',
          }),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTokens.danger),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: AppTokens.danger),
      );
    } finally {
      if (mounted) setState(() => _busyAction = null);
    }
  }

  Future<void> _sharePdf() async {
    if (_sharingPdf) return;
    setState(() => _sharingPdf = true);
    try {
      await ref.read(orderPdfServiceProvider).shareOrderPdf(widget.name);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('PDF Sales Order siap dibagikan.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: AppTokens.danger),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyiapkan PDF: $e'),
          backgroundColor: AppTokens.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _sharingPdf = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final outcome = widget.outcome;
    final result = outcome.result;
    final order = result.order;
    final statusColor = order.isClosed
        ? AppTokens.textMuted
        : order.isDraft
            ? AppTokens.warning
            : AppTokens.success;
    final busy = _busyAction != null || _sharingPdf;
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(orderDetailProvider(widget.name));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (outcome.fromCache)
            InfoBanner(
              text: 'Data cache — sinkron terakhir ${formatDateTime(outcome.syncedAt)}',
              icon: Icons.cloud_off_outlined,
              tone: AppStatusTone.warning,
            ),
          if (order.workflowState == 'Menunggu Persetujuan')
            const InfoBanner(
              text: 'Order sedang menunggu persetujuan Sales Manager.',
              icon: Icons.hourglass_top,
            ),
          if (order.workflowState == 'Menunggu Persetujuan Eskalasi')
            const InfoBanner(
              text:
                  'Order memerlukan persetujuan eskalasi Sales Manager karena limit piutang, invoice overdue, atau indikasi pisah nota.',
              icon: Icons.priority_high_outlined,
              tone: AppStatusTone.warning,
            ),
          if (order.requiresEscalation &&
              order.workflowState != 'Menunggu Persetujuan Eskalasi')
            const InfoBanner(
              text:
                  'Order ditandai eskalasi. Saat diajukan, persetujuan harus dilakukan Sales Manager di Desk.',
              icon: Icons.warning_amber_outlined,
              tone: AppStatusTone.warning,
            ),
          if (order.workflowState == 'Ditolak')
            const InfoBanner(
              text: 'Order ditolak. Perbaiki draft lalu ajukan kembali.',
              icon: Icons.report_problem_outlined,
              tone: AppStatusTone.danger,
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          order.customerName ?? order.customer,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      StatusChip(label: order.status ?? '-', color: statusColor),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text('${order.name} • ${order.customer}'),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      StatusChip(
                        label: order.isClosed
                            ? 'Closed'
                            : order.isDraft
                                ? 'Draft'
                                : 'Tersubmit',
                        color: statusColor,
                      ),
                      if (order.workflowState != null)
                        StatusChip(label: order.workflowState!, color: AppTokens.primaryDark),
                      if (order.requiresEscalation)
                        const StatusChip(
                          label: 'Eskalasi',
                          color: AppTokens.orange,
                        ),
                      if (order.customSfaUuid != null)
                        StatusChip(
                          label:
                              'UUID ${order.customSfaUuid!.substring(0, order.customSfaUuid!.length.clamp(0, 8))}',
                          color: AppTokens.textMuted,
                        ),
                    ],
                  ),
                  const Divider(),
                  _kv('Tanggal transaksi', formatDateTime(order.transactionDate)),
                  _kv('Tanggal kirim', formatDateTime(order.deliveryDate)),
                  _kv('Gudang', order.setWarehouse ?? '-'),
                  _kv('Price List', order.sellingPriceList ?? '-'),
                  if (order.customSfaStoreVisit != null)
                    _kv('Kunjungan', order.customSfaStoreVisit!),
                  _kv('Sales Person', order.salesPerson ?? '-'),
                  if ((order.escalationReason ?? '').isNotEmpty)
                    _kv('Alasan eskalasi', order.escalationReason!),
                  if (order.splitInvoiceFlag)
                    _kv(
                      'Pisah nota',
                      '${order.splitInvoiceCount} order • '
                          '${formatMoney(order.splitInvoiceTotal, currency: order.currency)}',
                    ),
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
                  Text(
                    'Tindakan',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (result.canEdit)
                        OutlinedButton.icon(
                          key: const Key('orderEditButton'),
                          onPressed: busy
                              ? null
                              : () => context.push(
                                    '/order-edit/${Uri.encodeQueryComponent(order.name)}',
                                  ),
                          icon: const Icon(Icons.edit_outlined),
                          label: const Text('Ubah Draft'),
                        ),
                      FilledButton.tonalIcon(
                        key: const Key('orderReceiptButton'),
                        onPressed: busy
                            ? null
                            : () => context.push(
                                  '/order-receipt/${Uri.encodeQueryComponent(order.name)}',
                                ),
                        icon: const Icon(Icons.print_outlined),
                        label: const Text('Cetak 58 mm'),
                      ),
                      OutlinedButton.icon(
                        key: const Key('orderSharePdfButton'),
                        onPressed: busy ? null : _sharePdf,
                        icon: _sharingPdf
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Bagikan PDF'),
                      ),
                      for (final action in result.actions.where(
                        (item) => item.action == 'Ajukan' || item.action == 'Perbaiki',
                      ))
                        FilledButton.icon(
                          key: Key('orderWorkflowButton-${action.action}'),
                          onPressed: busy ? null : () => _runWorkflow(action),
                          style: action.action == 'Tolak'
                              ? FilledButton.styleFrom(
                                  backgroundColor: AppTokens.danger,
                                )
                              : null,
                          icon: _busyAction == action.action
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.task_alt),
                          label: Text(action.action),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (result.comments.isNotEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Catatan (${result.comments.length})',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final comment in result.comments)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(comment.content),
                            Text(
                              [
                                if (comment.commentBy != null)
                                  comment.commentBy!,
                                formatDateTime(comment.creation),
                              ].where((e) => e.isNotEmpty).join(' • '),
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          if (result.warnings.isNotEmpty)
            Card(
              color: AppTokens.warningSoft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded, color: AppTokens.warning),
                        const SizedBox(width: 6),
                        Text(
                          'Peringatan',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    for (final warning in result.warnings)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• ${warning.message}'),
                      ),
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
                  Text(
                    'Item (${order.items.length})',
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  if (order.items.isEmpty)
                    const Text('Rincian item tidak tersedia pada cache ini.')
                  else
                    for (final item in order.items)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.itemName ?? item.itemCode,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    '${formatQty(item.qty)} ${item.uom ?? ''} × '
                                    '${formatMoney(item.rate, currency: order.currency)}'
                                    '${item.discountPercentage > 0 ? ' (diskon ${formatPercent(item.discountPercentage)})' : ''}'
                                    '${item.isFreeItem ? ' • BONUS' : ''}',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                  if (item.warehouse != null)
                                    Text(
                                      'Gudang: ${item.warehouse}',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                ],
                              ),
                            ),
                            Text(
                              formatMoney(item.amount, currency: order.currency),
                              style: const TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  _totalRow('Total qty', formatQty(order.totalQty)),
                  _totalRow('DPP', formatMoney(order.netTotal, currency: order.currency)),
                  _totalRow(
                    'PPN',
                    formatMoney(order.totalTaxesAndCharges, currency: order.currency),
                  ),
                  const Divider(),
                  _totalRow(
                    'Total',
                    formatMoney(order.displayTotal, currency: order.currency),
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          if (result.credit != null && (result.credit!.hasLimit || result.credit!.outstanding > 0))
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Limit Piutang',
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    _totalRow('Limit', formatMoney(result.credit!.creditLimit)),
                    _totalRow('Piutang', formatMoney(result.credit!.outstanding)),
                    if (result.credit!.remaining != null)
                      _totalRow('Sisa', formatMoney(result.credit!.remaining)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _kv(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            SizedBox(
              width: 140,
              child: Text(label, style: const TextStyle(fontSize: 12)),
            ),
            Expanded(child: Text(value, style: const TextStyle(fontSize: 13))),
          ],
        ),
      );

  Widget _totalRow(String label, String value, {bool bold = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(
              value,
              style: TextStyle(fontWeight: bold ? FontWeight.bold : FontWeight.normal),
            ),
          ],
        ),
      );
}
