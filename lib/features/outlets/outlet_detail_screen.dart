import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models/outlet.dart';
import '../../core/models/outlet_history.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../orders/order_providers.dart';
import 'outlet_providers.dart';
import '../../core/theme/app_tokens.dart';

class OutletDetailScreen extends ConsumerWidget {
  const OutletDetailScreen({super.key, required this.customer});

  final String customer;

  Future<void> _launch(BuildContext context, String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak dapat membuka tautan.')),
      );
    }
  }

  String _digits(String input) => input.replaceAll(RegExp(r'[^0-9]'), '');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detailAsync = ref.watch(outletDetailProvider(customer));
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Outlet')),
      body: detailAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ErrorView(
          message: error.toString(),
          onRetry: () => ref.invalidate(outletDetailProvider(customer)),
        ),
        data: (detail) => _buildContent(context, ref, detail),
      ),
    );
  }

  Widget _buildContent(BuildContext context, WidgetRef ref, OutletDetail detail) {
    final outlet = detail.outlet;
    final addressLine = detail.address?.singleLine ?? outlet.address ?? '';
    final phone =
        detail.contact?.mobileNo ?? detail.contact?.phone ?? outlet.mobileNo;
    final theme = Theme.of(context);

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(outletDetailProvider(customer));
        ref.invalidate(outletHistoryProvider(customer));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          ListTile(
            leading: const CircleAvatar(child: Icon(Icons.storefront)),
            title: Text(
              outlet.customerName,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            subtitle: Text(outlet.name),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                if (outlet.territory != null) StatusChip(label: outlet.territory!),
                if (outlet.customerGroup != null)
                  StatusChip(label: outlet.customerGroup!, color: AppTokens.textMuted),
                if (outlet.visitFrequency != null)
                  StatusChip(
                    label: 'Kunjungan: ${outlet.visitFrequency}',
                    color: AppTokens.primaryDark,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.location_on_outlined),
                  title: Text(
                    addressLine.isEmpty ? 'Alamat belum tersedia' : addressLine,
                  ),
                  subtitle: Text(
                    outlet.hasCoordinates
                        ? '${outlet.latitude!.toStringAsFixed(6)}, ${outlet.longitude!.toStringAsFixed(6)}'
                        : 'Koordinat geo-tag belum ada',
                  ),
                ),
                if (phone != null && phone.isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(phone),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Telepon',
                          icon: const Icon(Icons.call),
                          onPressed: () => _launch(context, 'tel:$phone'),
                        ),
                        IconButton(
                          tooltip: 'WhatsApp',
                          icon: const Icon(Icons.chat_outlined),
                          onPressed: () =>
                              _launch(context, 'https://wa.me/${_digits(phone)}'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          Card(
            child: Column(
              children: [
                _infoTile('Grup Pelanggan', outlet.customerGroup),
                _infoTile('Price List', outlet.defaultPriceList),
                _infoTile('Termin Pembayaran', outlet.paymentTerms),
                _infoTile('Sales Person', outlet.salesPerson),
                _infoTile('Frekuensi Kunjungan', outlet.visitFrequency),
                _infoTile('Kontak', detail.contact?.fullName),
                _infoTile('Email', detail.contact?.emailId),
              ],
            ),
          ),
          Builder(
            builder: (context) {
              final creditAsync = ref.watch(creditStatusProvider(outlet.name));
              return creditAsync.maybeWhen(
                data: (credit) {
                  if (!credit.hasLimit && credit.outstanding <= 0) {
                    return const SizedBox.shrink();
                  }
                  return Card(
                    child: ListTile(
                      leading: Icon(
                        Icons.account_balance_wallet_outlined,
                        color: credit.exceeded ? AppTokens.danger : null,
                      ),
                      title: const Text('Limit Piutang'),
                      subtitle: Text(
                        [
                          if (credit.hasLimit) 'Limit ${formatMoney(credit.creditLimit)}',
                          'Piutang ${formatMoney(credit.outstanding)}',
                          if (credit.remaining != null)
                            'Sisa ${formatMoney(credit.remaining)}',
                          if (credit.exceeded) 'Terlampaui',
                        ].join(' • '),
                        style: TextStyle(
                          fontSize: 12,
                          color: credit.exceeded ? AppTokens.danger : null,
                        ),
                      ),
                    ),
                  );
                },
                orElse: () => const SizedBox.shrink(),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => context.push(
                      '/checkin/${Uri.encodeComponent(outlet.name)}',
                    ),
                    icon: const Icon(Icons.add_location_alt_outlined),
                    label: const Text('Check-in'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/geo-tag/${Uri.encodeComponent(outlet.name)}',
                    ),
                    icon: const Icon(Icons.edit_location_alt_outlined),
                    label: const Text('Ajukan Geo-tag'),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push(
                      '/stock?customer=${Uri.encodeQueryComponent(outlet.name)}'
                      '&name=${Uri.encodeQueryComponent(outlet.customerName)}',
                    ),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Cek Stok'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => context.push(
                      '/order-new?customer=${Uri.encodeQueryComponent(outlet.name)}'
                      '&name=${Uri.encodeQueryComponent(outlet.customerName)}',
                    ),
                    icon: const Icon(Icons.receipt_long_outlined),
                    label: const Text('Buat Order'),
                  ),
                ),
              ],
            ),
          ),
          _OutletHistorySection(customer: outlet.name),
        ],
      ),
    );
  }

  Widget _infoTile(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return ListTile(
      dense: true,
      title: Text(label, style: const TextStyle(fontSize: 12)),
      subtitle: Text(value, style: const TextStyle(fontSize: 14)),
    );
  }
}

class _OutletHistorySection extends ConsumerWidget {
  const _OutletHistorySection({required this.customer});

  final String customer;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final historyAsync = ref.watch(outletHistoryProvider(customer));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            'Riwayat Outlet',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        historyAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: LinearProgressIndicator(),
          ),
          error: (error, _) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Gagal memuat riwayat: $error',
                    style: TextStyle(
                      color: theme.colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => ref.invalidate(outletHistoryProvider(customer)),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
          data: (history) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionHeader(context, 'Riwayat Order', history.orders.length),
              if (history.orders.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text('Belum ada order untuk outlet ini.'),
                )
              else
                for (final order in history.orders)
                  _OutletOrderHistoryCard(order: order),
              _sectionHeader(
                context,
                'Riwayat Faktur',
                history.invoices.length,
              ),
              if (history.invoices.isEmpty)
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: Text('Belum ada faktur untuk outlet ini.'),
                )
              else
                for (final invoice in history.invoices)
                  _OutletInvoiceHistoryCard(invoice: invoice),
            ],
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(BuildContext context, String title, int count) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Text(
        '$title ($count)',
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _OutletOrderHistoryCard extends StatelessWidget {
  const _OutletOrderHistoryCard({required this.order});

  final OutletOrderHistory order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = order.isClosed
        ? AppTokens.textMuted
        : order.isDraft
            ? AppTokens.warning
            : AppTokens.success;
    final label = order.isClosed
        ? 'Closed'
        : order.isDraft
            ? 'Draft'
            : 'Tersubmit';
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: InkWell(
        onTap: () => context.push(
          '/order/${Uri.encodeQueryComponent(order.name)}',
        ),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                order.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 4),
              Text(
                [
                  formatDate(order.transactionDate),
                  formatMoney(order.displayTotal, currency: order.currency),
                ].join(' • '),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  StatusChip(label: label, color: color),
                  if (order.workflowState != null &&
                      order.workflowState!.isNotEmpty)
                    StatusChip(label: order.workflowState!, color: AppTokens.primaryDark),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OutletInvoiceHistoryCard extends StatelessWidget {
  const _OutletInvoiceHistoryCard({required this.invoice});

  final OutletInvoiceHistory invoice;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final String label;
    final Color color;
    if (invoice.isReturn) {
      label = 'Retur';
      color = AppTokens.orange;
    } else if (invoice.isDraft) {
      label = 'Draft';
      color = AppTokens.warning;
    } else if (invoice.isPaid) {
      label = 'Lunas';
      color = AppTokens.success;
    } else if (invoice.isOverdue) {
      label = 'Jatuh tempo';
      color = AppTokens.danger;
    } else {
      label = 'Belum lunas';
      color = AppTokens.textMuted;
    }
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 4, 12, 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              invoice.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              [
                formatDate(invoice.postingDate),
                if (invoice.dueDate != null)
                  'Jatuh tempo ${formatDate(invoice.dueDate)}',
                formatMoney(invoice.displayTotal, currency: invoice.currency),
              ].join(' • '),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                StatusChip(label: label, color: color),
                if (invoice.isUnpaid)
                  StatusChip(
                    label:
                        'Sisa ${formatMoney(invoice.outstandingAmount, currency: invoice.currency)}',
                    color: invoice.isOverdue ? AppTokens.danger : AppTokens.warning,
                  ),
                if (invoice.isReturn && invoice.returnAgainst != null)
                  StatusChip(
                    label: 'Dari ${invoice.returnAgainst}',
                    color: AppTokens.textMuted,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
