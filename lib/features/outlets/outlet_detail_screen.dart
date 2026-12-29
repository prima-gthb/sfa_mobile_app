import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/models/outlet.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../orders/order_providers.dart';
import 'outlet_providers.dart';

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
                  StatusChip(label: outlet.customerGroup!, color: Colors.blueGrey),
                if (outlet.visitFrequency != null)
                  StatusChip(
                    label: 'Kunjungan: ${outlet.visitFrequency}',
                    color: Colors.teal,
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
                        color: credit.exceeded ? Colors.red : null,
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
                          color: credit.exceeded ? Colors.red.shade700 : null,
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
