import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config_providers.dart';
import '../../core/models/supervision.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'dashboard_providers.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  String _period = 'today';

  static const _periods = [
    ('today', 'Hari Ini'),
    ('week', 'Minggu Ini'),
    ('month', 'Bulan Ini'),
  ];

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final dashboardAsync = ref.watch(dashboardProvider(_period));
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard Pribadi')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    profile?.fullName ?? 'Salesman',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final item in _periods)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(item.$2),
                      selected: _period == item.$1,
                      onSelected: (_) => setState(() => _period = item.$1),
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () async {
                ref.invalidate(dashboardProvider(_period));
              },
              child: dashboardAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => ListView(
                  children: [
                    ErrorView(
                      message: error.toString(),
                      onRetry: () => ref.invalidate(dashboardProvider(_period)),
                    ),
                  ],
                ),
                data: (data) => _DashboardContent(data: data),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({required this.data});

  final DashboardData data;

  @override
  Widget build(BuildContext context) {
    final summary = data.summary;
    final totals = data.totals;
    return ListView(
      padding: const EdgeInsets.only(bottom: 24),
      children: [
        if (summary != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: _MetricGrid(
              items: [
                (
                  'Target Omset',
                  formatMoney(summary.targetAmount, currency: 'IDR'),
                  'Capaian ${formatPercent(summary.achievementPct)}',
                  Icons.flag_outlined,
                  null,
                ),
                (
                  'Capaian Omset',
                  formatMoney(summary.actualAmount, currency: 'IDR'),
                  'Invoice ${formatMoney(summary.salesInvoiceAmount, currency: 'IDR')}',
                  Icons.trending_up,
                  Colors.green,
                ),
                (
                  'Piutang',
                  formatMoney(summary.outstandingAmount, currency: 'IDR'),
                  'SO belum tertagih ${formatMoney(summary.orderUnbilledAmount, currency: 'IDR')}',
                  Icons.account_balance_wallet_outlined,
                  Colors.orange,
                ),
                (
                  'Call',
                  '${summary.effectiveCalls}/${summary.totalCalls}',
                  'Target ${summary.targetCalls} • Additional ${summary.additionalCalls}',
                  Icons.call_outlined,
                  null,
                ),
                (
                  'Strike Rate',
                  formatPercent(summary.strikeRate),
                  '${summary.completedVisits} kunjungan selesai',
                  Icons.track_changes,
                  Colors.teal,
                ),
                (
                  'Absensi',
                  summary.clockedIn ? 'Hadir' : (summary.clockedInLabel ?? 'Belum absen'),
                  summary.lastCheckin == null
                      ? 'Belum ada log'
                      : 'Terakhir ${formatTime(summary.lastCheckin)}',
                  Icons.how_to_reg_outlined,
                  summary.clockedIn ? Colors.green : Colors.blueGrey,
                ),
              ],
            ),
          ),
          if (summary.lastSync != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
              child: Card(
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.sync),
                  title: Text('Sinkron terakhir: ${formatDateTime(summary.lastSync!.finishedAt)}'),
                  subtitle: Text(
                    '${summary.lastSync!.status ?? '-'} • ${summary.lastSync!.totalRecords} operasi',
                  ),
                ),
              ),
            ),
        ],
        if (summary == null && totals != null) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: _MetricGrid(
              items: [
                (
                  'Total Target',
                  formatMoney(totals.targetAmount, currency: 'IDR'),
                  'Capaian ${formatPercent(totals.achievementPct)}',
                  Icons.flag_outlined,
                  null,
                ),
                (
                  'Total Capaian',
                  formatMoney(totals.actualAmount, currency: 'IDR'),
                  'Piutang ${formatMoney(totals.outstandingAmount, currency: 'IDR')}',
                  Icons.trending_up,
                  Colors.green,
                ),
                (
                  'Total Call',
                  '${totals.effectiveCalls}/${totals.totalCalls}',
                  'Strike rate ${formatPercent(totals.strikeRate)}',
                  Icons.call_outlined,
                  null,
                ),
              ],
            ),
          ),
          if (data.teamSummary.isNotEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Text(
                'Ringkasan Tim',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          for (final row in data.teamSummary)
            Card(
              child: ListTile(
                dense: true,
                title: Text(row.displayName),
                subtitle: Text(
                  'Omset ${formatMoney(row.actualAmount, currency: 'IDR')} • '
                  'Target ${formatMoney(row.targetAmount, currency: 'IDR')}',
                ),
                trailing: StatusChip(label: formatPercent(row.achievementPct)),
              ),
            ),
        ],
        if (data.trend.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tren Omset',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        for (final point in data.trend.where((p) => p.amount != 0).take(12))
                          Chip(
                            label: Text(
                              '${formatDate(point.date)} • ${formatMoney(point.amount, currency: 'IDR')}',
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        if (data.trend.every((p) => p.amount == 0))
                          const Text('Belum ada omset pada periode ini.'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        if (data.recentVisits.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Kunjungan Terbaru',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          for (final visit in data.recentVisits)
            Card(
              child: ListTile(
                dense: true,
                onTap: () => context.push('/visit/${visit.name}'),
                title: Text(visit.customerName ?? visit.customer ?? visit.name),
                subtitle: Text(
                  [
                    formatDateTime(visit.checkinTime),
                    visit.status ?? '-',
                    if (visit.geoStatus != null) visit.geoStatus!,
                  ].join(' • '),
                ),
                trailing: visit.hasOrder
                    ? const Icon(Icons.shopping_cart_checkout, color: Colors.green)
                    : const Icon(Icons.remove_shopping_cart_outlined),
              ),
            ),
        ],
        if (data.recentOrders.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Order Terbaru',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ),
          for (final order in data.recentOrders)
            Card(
              child: ListTile(
                dense: true,
                onTap: () => context.push('/order/${order.name}'),
                title: Text(order.customerName ?? order.customer ?? order.name),
                subtitle: Text(
                  [
                    order.name,
                    order.status ?? '-',
                    formatMoney(order.grandTotal, currency: order.currency),
                  ].join(' • '),
                ),
                trailing: StatusChip(label: order.workflowState ?? order.status ?? '-'),
              ),
            ),
        ],
      ],
    );
  }
}

class _MetricGrid extends StatelessWidget {
  const _MetricGrid({required this.items});

  final List<(String, String, String?, IconData?, Color?)> items;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              SizedBox(
                width: width,
                child: MetricCard(
                  title: item.$1,
                  value: item.$2,
                  subtitle: item.$3,
                  icon: item.$4,
                  color: item.$5,
                ),
              ),
          ],
        );
      },
    );
  }
}
