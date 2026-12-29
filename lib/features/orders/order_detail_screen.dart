import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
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
        data: (outcome) => _OrderDetailContent(outcome: outcome),
      ),
    );
  }
}

class _OrderDetailContent extends StatelessWidget {
  const _OrderDetailContent({required this.outcome});

  final OrderDetailOutcome outcome;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final result = outcome.result;
    final order = result.order;
    final statusColor = order.isClosed
        ? Colors.blueGrey
        : order.isDraft
            ? Colors.orange
            : Colors.green;
    return RefreshIndicator(
      onRefresh: () async {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          if (outcome.fromCache)
            InfoBanner(
              text: 'Data cache — sinkron terakhir ${formatDateTime(outcome.syncedAt)}',
              icon: Icons.cloud_off_outlined,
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
                        StatusChip(label: order.workflowState!, color: Colors.indigo),
                      if (order.customSfaUuid != null)
                        StatusChip(
                          label: 'UUID ${order.customSfaUuid!.substring(0, order.customSfaUuid!.length.clamp(0, 8))}',
                          color: Colors.blueGrey,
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
                  _kv('Sales Person', order.customSfaSalesPerson ?? '-'),
                ],
              ),
            ),
          ),
          if (result.warnings.isNotEmpty)
            Card(
              color: Colors.orange.shade50,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800),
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
                  _totalRow('Net total', formatMoney(order.netTotal, currency: order.currency)),
                  _totalRow(
                    'Pajak',
                    formatMoney(order.totalTaxesAndCharges, currency: order.currency),
                  ),
                  const Divider(),
                  _totalRow(
                    'Grand total',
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
