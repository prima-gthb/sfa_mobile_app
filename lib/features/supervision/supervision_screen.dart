import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config_providers.dart';
import '../../core/models/supervision.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'supervision_providers.dart';

class SupervisionScreen extends ConsumerStatefulWidget {
  const SupervisionScreen({super.key});

  @override
  ConsumerState<SupervisionScreen> createState() => _SupervisionScreenState();
}

class _SupervisionScreenState extends ConsumerState<SupervisionScreen> {
  String _period = 'today';

  static const _periods = [
    ('today', 'Hari Ini'),
    ('week', 'Minggu Ini'),
    ('month', 'Bulan Ini'),
  ];

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final isManager = profile?.isSalesManager ?? false;
    if (!isManager) {
      return Scaffold(
        appBar: AppBar(title: const Text('Supervisi Tim')),
        body: const ErrorView(
          message: 'Menu supervisi hanya tersedia untuk Sales Manager.',
        ),
      );
    }
    final showLocation = ref.watch(sfaConfigProvider).locationTrackingEnabled;
    final tabs = <Tab>[
      const Tab(text: 'Ringkasan'),
      const Tab(text: 'Tim'),
      const Tab(text: 'Rute'),
      const Tab(text: 'Peringatan'),
      if (showLocation) const Tab(text: 'Lokasi'),
    ];
    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Supervisi Tim'),
          bottom: TabBar(isScrollable: true, tabs: tabs),
        ),
        body: Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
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
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      'Periode untuk Ringkasan, Rute, Peringatan',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _SummaryTab(period: _period),
                  const _TeamTab(),
                  _RoutesTab(period: _period),
                  _AlertsTab(period: _period),
                  if (showLocation) const _LocationTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryTab extends ConsumerWidget {
  const _SummaryTab({required this.period});

  final String period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showLocation = ref.watch(sfaConfigProvider).locationTrackingEnabled;
    final summaryAsync = ref.watch(supervisionSummaryProvider(period));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(supervisionSummaryProvider(period)),
      child: summaryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            ErrorView(
              message: error.toString(),
              onRetry: () => ref.invalidate(supervisionSummaryProvider(period)),
            ),
          ],
        ),
        data: (summary) {
          final totals = summary.totals;
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Total Tim • ${formatDate(summary.period.fromDate)} s/d ${formatDate(summary.period.toDate)}',
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 6,
                          children: [
                            _stat(
                              'Target',
                              formatMoney(totals.targetAmount, currency: 'IDR'),
                            ),
                            _stat(
                              'Capaian',
                              formatMoney(totals.actualAmount, currency: 'IDR'),
                            ),
                            _stat(
                              'Capaian %',
                              formatPercent(totals.achievementPct),
                            ),
                            _stat(
                              'Piutang',
                              formatMoney(
                                totals.outstandingAmount,
                                currency: 'IDR',
                              ),
                            ),
                            _stat(
                              'Call',
                              '${totals.effectiveCalls}/${totals.totalCalls}',
                            ),
                            _stat(
                              'Strike Rate',
                              formatPercent(totals.strikeRate),
                            ),
                            _stat('Kunjungan', '${totals.completedVisits}'),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (summary.rows.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Tidak ada anggota tim dalam scope Anda.'),
                ),
              for (final row in summary.rows)
                _SummaryRowCard(row: row, showLocation: showLocation),
            ],
          );
        },
      ),
    );
  }
}

Widget _stat(String label, String value) {
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: const TextStyle(fontSize: 11)),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
    ],
  );
}

class _SummaryRowCard extends StatelessWidget {
  const _SummaryRowCard({required this.row, required this.showLocation});

  final SalesSummaryRow row;
  final bool showLocation;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    row.displayName,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                StatusChip(
                  label: row.clockedIn
                      ? 'Hadir'
                      : (row.clockedInLabel ?? 'Belum absen'),
                  color: row.clockedIn ? Colors.green : Colors.blueGrey,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _stat('Target', formatMoney(row.targetAmount, currency: 'IDR')),
                _stat(
                  'Capaian',
                  formatMoney(row.actualAmount, currency: 'IDR'),
                ),
                _stat('Capaian %', formatPercent(row.achievementPct)),
                _stat(
                  'Piutang',
                  formatMoney(row.outstandingAmount, currency: 'IDR'),
                ),
                _stat('Target Call', '${row.targetCalls}'),
                _stat('Total Call', '${row.totalCalls}'),
                _stat('Additional', '${row.additionalCalls}'),
                _stat('Effective', '${row.effectiveCalls}'),
                _stat('Strike Rate', formatPercent(row.strikeRate)),
              ],
            ),
            if (row.lastSync != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Sinkron terakhir: ${formatDateTime(row.lastSync!.finishedAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            if (showLocation && row.lastLocation != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Lokasi: ${row.lastLocation!.latitude?.toStringAsFixed(5)}, '
                  '${row.lastLocation!.longitude?.toStringAsFixed(5)} '
                  '(${formatMeters(row.lastLocation!.accuracy)})',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TeamTab extends ConsumerWidget {
  const _TeamTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final showLocation = ref.watch(sfaConfigProvider).locationTrackingEnabled;
    final teamAsync = ref.watch(supervisionTeamProvider);
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(supervisionTeamProvider),
      child: teamAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            ErrorView(
              message: error.toString(),
              onRetry: () => ref.invalidate(supervisionTeamProvider),
            ),
          ],
        ),
        data: (team) {
          if (team.members.isEmpty) {
            return ListView(
              children: const [
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Tidak ada anggota tim.'),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (final member in team.members)
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                member.displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            StatusChip(
                              label: member.clockedIn ? 'Hadir' : 'Belum absen',
                              color: member.clockedIn
                                  ? Colors.green
                                  : Colors.blueGrey,
                            ),
                            if (member.attendance?.mockToday ?? false) ...[
                              const SizedBox(width: 6),
                              const StatusChip(
                                label: 'Mock GPS',
                                color: Colors.redAccent,
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text('Kunjungan hari ini: ${member.todayVisitsCount}'),
                        if (member.lastVisit != null)
                          Text(
                            'Kunjungan terakhir: ${member.lastVisit!.customerName ?? member.lastVisit!.customer ?? '-'} '
                            '(${formatTime(member.lastVisit!.checkinTime)})',
                          ),
                        Text(
                          'Sinkron terakhir: ${formatDateTime(member.lastSync?.finishedAt)}',
                        ),
                        if (showLocation &&
                            member.consentGiven &&
                            member.lastLocation != null)
                          Text(
                            'Lokasi terakhir: ${member.lastLocation!.latitude?.toStringAsFixed(5)}, '
                            '${member.lastLocation!.longitude?.toStringAsFixed(5)} '
                            '(${formatTime(member.lastLocation!.recordedAt)})',
                          ),
                        if (showLocation &&
                            !(member.consentGiven &&
                                member.lastLocation != null))
                          Text(
                            member.consentGiven
                                ? 'Lokasi: belum ada titik pada jendela absensi.'
                                : 'Lokasi: belum ada persetujuan pelacakan.',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _RoutesTab extends ConsumerWidget {
  const _RoutesTab({required this.period});

  final String period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routesAsync = ref.watch(supervisionRoutesProvider(period));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(supervisionRoutesProvider(period)),
      child: routesAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            ErrorView(
              message: error.toString(),
              onRetry: () => ref.invalidate(supervisionRoutesProvider(period)),
            ),
          ],
        ),
        data: (routes) {
          if (routes.routes.isEmpty) {
            return ListView(
              children: const [
                Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Tidak ada rute atau kunjungan pada periode ini.',
                  ),
                ),
              ],
            );
          }
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              for (final group in routes.routes)
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${group.salesPersonName ?? group.salesPerson} • ${formatDate(group.visitDate)}',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if (group.routePlan != null) group.routePlan!,
                            if (group.weekOfMonth != null)
                              'Minggu ${group.weekOfMonth}',
                            'Rencana ${group.summary.planned}',
                            'Dikunjungi ${group.summary.visited}',
                            'Selesai ${group.summary.completed}',
                            'Terlewat ${group.summary.missed}',
                            'Additional ${group.summary.additional}',
                          ].join(' • '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (group.stops.isNotEmpty) ...[
                          const SizedBox(height: 8),
                          const Text(
                            'Stop Rencana',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          for (final stop in group.stops)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                radius: 14,
                                child: Text(
                                  '${stop.sequence ?? '-'}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                              title: Text(stop.customerName ?? stop.customer),
                              subtitle: Text(
                                [
                                  stop.actualStatus ?? '-',
                                  if (stop.visit?.checkinTime != null)
                                    formatTime(stop.visit!.checkinTime),
                                  if (stop.visit?.geoStatus != null)
                                    stop.visit!.geoStatus!,
                                ].join(' • '),
                              ),
                              trailing: StatusChip(
                                label: stop.actualStatus ?? '-',
                                color: stop.actualStatus == 'Completed'
                                    ? Colors.green
                                    : stop.actualStatus == 'Missed'
                                    ? Colors.redAccent
                                    : Colors.orange,
                              ),
                            ),
                        ],
                        if (group.additionalVisits.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          const Text(
                            'Kunjungan Additional',
                            style: TextStyle(fontWeight: FontWeight.w600),
                          ),
                          for (final visit in group.additionalVisits)
                            ListTile(
                              dense: true,
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                visit.customerName ??
                                    visit.customer ??
                                    visit.name,
                              ),
                              subtitle: Text(
                                [
                                  formatTime(visit.checkinTime),
                                  visit.status ?? '-',
                                  if (visit.noOrderReason != null)
                                    visit.noOrderReason!,
                                ].join(' • '),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _AlertsTab extends ConsumerWidget {
  const _AlertsTab({required this.period});

  final String period;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alertsAsync = ref.watch(supervisionAlertsProvider(period));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(supervisionAlertsProvider(period)),
      child: alertsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            ErrorView(
              message: error.toString(),
              onRetry: () => ref.invalidate(supervisionAlertsProvider(period)),
            ),
          ],
        ),
        data: (result) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusChip(
                      label:
                          'Luar radius ${result.counts['outside_radius'] ?? 0}',
                    ),
                    StatusChip(
                      label:
                          'Mock ${(result.counts['mock_location'] ?? 0) + (result.counts['mock_attendance'] ?? 0)}',
                      color: Colors.redAccent,
                    ),
                    StatusChip(
                      label: 'GPS mati ${result.counts['gps_off'] ?? 0}',
                    ),
                    StatusChip(
                      label:
                          'Outlet lama ${result.counts['stale_outlet'] ?? 0}',
                    ),
                  ],
                ),
              ),
              if (result.alerts.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Tidak ada peringatan pada periode ini.'),
                ),
              for (final alert in result.alerts)
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: ListTile(
                    title: Text(
                      alert.message ??
                          '${alert.code} ${alert.customerName ?? alert.customer ?? ''}',
                    ),
                    subtitle: Text(
                      [
                        alert.salesPersonName ?? '-',
                        if (alert.customerName != null) alert.customerName!,
                        if (alert.date != null) formatDate(alert.date),
                        alert.code,
                      ].join(' • '),
                    ),
                    trailing: StatusChip(
                      label: alert.severity,
                      color: alert.severity == 'high'
                          ? Colors.redAccent
                          : alert.severity == 'warning'
                          ? Colors.orange
                          : Colors.blueGrey,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _LocationTab extends ConsumerWidget {
  const _LocationTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locationAsync = ref.watch(supervisionLocationProvider(''));
    return RefreshIndicator(
      onRefresh: () async => ref.invalidate(supervisionLocationProvider('')),
      child: locationAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => ListView(
          children: [
            ErrorView(
              message: error.toString(),
              onRetry: () => ref.invalidate(supervisionLocationProvider('')),
            ),
          ],
        ),
        data: (location) {
          return ListView(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: InfoBanner(
                  text:
                      'Tanggal ${formatDate(location.date)} • Lokasi hanya dilacak antara absen masuk-pulang dengan persetujuan karyawan. Masa simpan ${location.retentionDays} hari (sebelum ${formatDate(location.retentionCutoff)} dihapus).',
                  icon: Icons.privacy_tip_outlined,
                ),
              ),
              for (final member in location.members)
                Card(
                  margin: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                member.displayName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            StatusChip(
                              label: member.consentGiven
                                  ? 'Ada persetujuan'
                                  : 'Tanpa persetujuan',
                              color: member.consentGiven
                                  ? Colors.green
                                  : Colors.blueGrey,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Jendela: ${member.trackingWindow ?? 'absen masuk - absen pulang'}',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (member.attendance?.todayIn == null)
                          const Text('Belum absen masuk pada tanggal ini.')
                        else
                          Text(
                            'Absen: ${formatTime(member.attendance?.todayIn)} s/d ${formatTime(member.attendance?.todayOut)}',
                          ),
                        if (!member.consentGiven)
                          const Text(
                            'Titik lokasi tidak ditampilkan karena belum ada persetujuan.',
                          )
                        else if (member.pointCount == 0)
                          const Text(
                            'Tidak ada titik lokasi dalam jendela absensi.',
                          )
                        else ...[
                          Text('Jumlah titik: ${member.pointCount}'),
                          if (member.lastPoint != null)
                            Text(
                              'Terakhir: ${member.lastPoint!.latitude?.toStringAsFixed(5)}, '
                              '${member.lastPoint!.longitude?.toStringAsFixed(5)} '
                              '± ${formatMeters(member.lastPoint!.accuracy)} '
                              'pada ${formatDateTime(member.lastPoint!.recordedAt)}',
                            ),
                          if (member.points.any((p) => p.isMockLocation))
                            const Text(
                              'Terdeteksi titik mock location pada track.',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                        ],
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
