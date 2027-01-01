import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/canvass.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'canvass_providers.dart';
import '../../core/theme/app_tokens.dart';

class CanvassHistoryScreen extends ConsumerWidget {
  const CanvassHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(canvassHistoryProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Canvass'),
        actions: [
          IconButton(
            tooltip: 'Muat ulang',
            onPressed: () => ref.invalidate(canvassHistoryProvider),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(canvassHistoryProvider),
        child: historyAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            children: [
              ErrorView(
                message: e.toString(),
                onRetry: () => ref.invalidate(canvassHistoryProvider),
              ),
            ],
          ),
          data: (history) {
            return ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Text(
                    'Sesi Canvass',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                if (history.sessions.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada sesi canvass.'),
                  ),
                for (final session in history.sessions) _SessionTile(session: session),
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                  child: Text(
                    'Nota & Retur',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                if (history.invoices.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('Belum ada nota canvass.'),
                  ),
                for (final invoice in history.invoices) _InvoiceTile(invoice: invoice),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final CanvassSession session;

  @override
  Widget build(BuildContext context) {
    final color = switch (session.status) {
      'Reconciled' => AppTokens.success,
      'Closed' => AppTokens.textMuted,
      'Open' => AppTokens.warning,
      _ => AppTokens.textSubtle,
    };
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
                    '${session.name} • ${formatDate(session.sessionDate)}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                StatusChip(label: session.status, color: color),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              session.vehicleWarehouseName ?? session.vehicleWarehouse ?? '-',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                Text('Invoiced ${formatMoney(session.totalInvoiced, currency: 'IDR')}'),
                Text('Collected ${formatMoney(session.totalCollected, currency: 'IDR')}'),
                Text('Returns ${formatMoney(session.totalReturns, currency: 'IDR')}'),
                Text('Kas ${formatMoney(session.cashExpected, currency: 'IDR')}'),
                if (session.isClosed || session.isReconciled)
                  Text('Selisih ${formatMoney(session.varianceAmount, currency: 'IDR')}'),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _InvoiceTile extends StatelessWidget {
  const _InvoiceTile({required this.invoice});

  final CanvassInvoice invoice;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        onTap: () => context.push('/receipt/${invoice.name}'),
        title: Text(invoice.customerName ?? invoice.customer ?? invoice.name),
        subtitle: Text(
          [
            invoice.name,
            formatDate(invoice.postingDate),
            if (invoice.isReturn) 'Retur' else 'Penjualan',
            if (invoice.session != null) invoice.session!,
          ].join(' • '),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatMoney(invoice.grandTotal, currency: invoice.currency),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            StatusChip(
              label: invoice.isReturn ? 'Retur' : (invoice.status ?? '-'),
              color: invoice.isReturn ? AppTokens.orange : AppTokens.success,
            ),
          ],
        ),
      ),
    );
  }
}
