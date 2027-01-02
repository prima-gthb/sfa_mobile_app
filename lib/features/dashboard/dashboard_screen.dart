import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config_providers.dart';
import '../../core/models/supervision.dart';
import '../../core/models/user_profile.dart';
import '../../core/theme/app_tokens.dart';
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

  Future<void> _reload() async {
    ref.invalidate(dashboardProvider(_period));
    try {
      await ref.read(dashboardProvider(_period).future);
    } catch (_) {
      // Error ditampilkan lewat state provider.
    }
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(userProfileProvider);
    final dashboardAsync = ref.watch(dashboardProvider(_period));
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Dashboard Pribadi',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            key: const Key('dashboardRefreshButton'),
            tooltip: 'Muat ulang',
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _reload,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            _DashboardHeader(profile: profile),
            _PeriodSelector(
              period: _period,
              periods: _periods,
              onChanged: (period) => setState(() => _period = period),
            ),
            dashboardAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.symmetric(vertical: 64),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => ErrorView(
                message: error.toString(),
                onRetry: () => ref.invalidate(dashboardProvider(_period)),
              ),
              data: (data) => _DashboardContent(data: data),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  const _DashboardHeader({required this.profile});

  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fullName = profile?.fullName.trim();
    final displayName = (fullName == null || fullName.isEmpty)
        ? 'Salesman'
        : fullName;
    final subtitle = profile?.salesPerson != null
        ? 'Sales Person: ${profile!.salesPerson}'
              '${profile!.company != null ? ' • ${profile!.company}' : ''}'
        : 'Ringkasan performa & aktivitas lapangan';
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 12, 4),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $displayName',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(subtitle, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTokens.primarySoft,
              shape: BoxShape.circle,
              border: Border.all(color: AppTokens.primaryBorder),
            ),
            child: Text(
              _initials(displayName),
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppTokens.primaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.period,
    required this.periods,
    required this.onChanged,
  });

  final String period;
  final List<(String, String)> periods;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
      child: Row(
        children: [
          for (final item in periods)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(item.$2),
                selected: period == item.$1,
                showCheckmark: false,
                onSelected: (_) => onChanged(item.$1),
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: period == item.$1
                      ? FontWeight.w600
                      : FontWeight.w500,
                  color: period == item.$1
                      ? AppTokens.primaryDark
                      : AppTokens.textMuted,
                ),
                selectedColor: AppTokens.primarySoft,
                backgroundColor: AppTokens.surface,
                side: BorderSide(
                  color: period == item.$1
                      ? AppTokens.primaryBorder
                      : AppTokens.border,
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
    final hasData =
        summary != null ||
        totals != null ||
        data.trend.isNotEmpty ||
        data.recentVisits.isNotEmpty ||
        data.recentOrders.isNotEmpty ||
        data.teamSummary.isNotEmpty;
    if (!hasData) {
      return const Padding(
        padding: EdgeInsets.only(top: 48),
        child: EmptyState(
          icon: Icons.insights_outlined,
          title: 'Belum ada data dashboard',
          message: 'Data performa akan muncul setelah sinkronisasi dan aktivitas tercatat.',
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (summary != null) ...[
          _AchievementCard(summary: summary, period: data.period),
          const SectionHeader(title: 'Ringkasan Aktivitas'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: MetricGrid(
              items: [
                (
                  'Piutang',
                  formatMoney(summary.outstandingAmount, currency: 'IDR'),
                  'SO belum tertagih ${formatMoney(summary.orderUnbilledAmount, currency: 'IDR')}',
                  Icons.account_balance_wallet_outlined,
                  AppTokens.warning,
                ),
                (
                  'Call',
                  '${summary.effectiveCalls}/${summary.totalCalls}',
                  'Target ${summary.targetCalls} • Additional ${summary.additionalCalls}',
                  Icons.call_outlined,
                  AppTokens.primary,
                ),
                (
                  'Strike Rate',
                  formatPercent(summary.strikeRate),
                  '${summary.completedVisits} kunjungan selesai',
                  Icons.track_changes,
                  AppTokens.primaryDark,
                ),
                (
                  'Absensi',
                  summary.clockedIn
                      ? 'Hadir'
                      : (summary.clockedInLabel ?? 'Belum absen'),
                  summary.lastCheckin == null
                      ? 'Belum ada log'
                      : 'Terakhir ${formatTime(summary.lastCheckin)}',
                  Icons.how_to_reg_outlined,
                  summary.clockedIn ? AppTokens.success : AppTokens.textMuted,
                ),
              ],
            ),
          ),
          if (summary.lastSync != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
              child: _SyncInfoCard(sync: summary.lastSync!),
            ),
        ] else if (totals != null) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: MetricGrid(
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
                  AppTokens.success,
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
          if (data.teamSummary.isNotEmpty) ...[
            SectionHeader(
              title: 'Ringkasan Tim',
              trailing: StatusChip(
                label: '${data.teamSummary.length} anggota',
                tone: AppStatusTone.neutral,
              ),
            ),
            _TeamSummaryCard(rows: data.teamSummary),
          ],
        ],
        if (data.trend.isNotEmpty) _TrendSection(points: data.trend),
        if (data.recentVisits.isNotEmpty)
          _RecentVisitsSection(visits: data.recentVisits),
        if (data.recentOrders.isNotEmpty)
          _RecentOrdersSection(orders: data.recentOrders),
      ],
    );
  }
}

class _AchievementCard extends StatelessWidget {
  const _AchievementCard({required this.summary, required this.period});

  final SalesSummaryRow summary;
  final PeriodRange period;

  @override
  Widget build(BuildContext context) {
    final pct = summary.achievementPct;
    final progress = (pct / 100).clamp(0.0, 1.0).toDouble();
    final range = _periodRangeLabel(period);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 2),
      child: Container(
        key: const Key('dashboardAchievementCard'),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTokens.primary, AppTokens.primaryDark],
          ),
          borderRadius: BorderRadius.circular(AppTokens.radiusCard + 2),
          boxShadow: [
            BoxShadow(
              color: AppTokens.primary.withValues(alpha: 0.24),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(AppTokens.radiusCard + 2),
          child: Stack(
            children: [
              Positioned(right: -28, top: -34, child: _glowCircle(128)),
              Positioned(right: 44, bottom: -46, child: _glowCircle(104)),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.22),
                            ),
                          ),
                          child: const Icon(
                            Icons.flag_outlined,
                            size: 17,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Capaian Omset',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                  height: 1.3,
                                ),
                              ),
                              if (range != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 1),
                                  child: Text(
                                    range,
                                    maxLines: 2,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      color: Colors.white.withValues(
                                        alpha: 0.8,
                                      ),
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.28),
                            ),
                          ),
                          child: Text(
                            formatPercent(pct),
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(summary.actualAmount, currency: 'IDR'),
                        style: const TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.4,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Target ${formatMoney(summary.targetAmount, currency: 'IDR')}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Colors.white.withValues(alpha: 0.86),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.22),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _HeroStat(
                            label: 'Invoice',
                            value: formatMoney(
                              summary.salesInvoiceAmount,
                              currency: 'IDR',
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 30,
                          margin: const EdgeInsets.symmetric(horizontal: 10),
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                        Expanded(
                          child: _HeroStat(
                            label: 'SO Belum Tertagih',
                            value: formatMoney(
                              summary.orderUnbilledAmount,
                              currency: 'IDR',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _glowCircle(double size) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: Colors.white.withValues(alpha: 0.07),
    ),
  );
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 10.5,
            color: Colors.white.withValues(alpha: 0.78),
            height: 1.3,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _SyncInfoCard extends StatelessWidget {
  const _SyncInfoCard({required this.sync});

  final SyncSummary sync;

  @override
  Widget build(BuildContext context) {
    final tone = _syncTone(sync.status);
    final status = (sync.status ?? '').trim();
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppTokens.surface,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppTokens.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _IconBadge(icon: Icons.cloud_done_outlined, tone: tone),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Sinkron terakhir',
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppTokens.textMuted,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      formatDateTime(sync.finishedAt),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppTokens.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (status.isNotEmpty || sync.totalRecords > 0) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                if (status.isNotEmpty) StatusChip(label: status, tone: tone),
                StatusChip(
                  label: '${sync.totalRecords} operasi',
                  tone: AppStatusTone.neutral,
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TeamSummaryCard extends StatelessWidget {
  const _TeamSummaryCard({required this.rows});

  final List<SalesSummaryRow> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 5),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const Divider(height: 1, indent: 12, endIndent: 12),
              _TeamSummaryRow(row: rows[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class _TeamSummaryRow extends StatelessWidget {
  const _TeamSummaryRow({required this.row});

  final SalesSummaryRow row;

  @override
  Widget build(BuildContext context) {
    final pct = row.achievementPct;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTokens.primarySoft,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTokens.primaryBorder),
            ),
            child: Text(
              _initials(row.displayName),
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppTokens.primaryDark,
              ),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.text,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Omset ${formatMoney(row.actualAmount, currency: 'IDR')} • '
                  'Target ${formatMoney(row.targetAmount, currency: 'IDR')}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: (pct / 100).clamp(0.0, 1.0).toDouble(),
                    minHeight: 4,
                    backgroundColor: AppTokens.primarySoftStrong,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          StatusChip(label: formatPercent(pct), tone: _achievementTone(pct)),
        ],
      ),
    );
  }
}

class _TrendSection extends StatelessWidget {
  const _TrendSection({required this.points});

  final List<DashboardTrendPoint> points;

  @override
  Widget build(BuildContext context) {
    final total = points.fold<double>(0, (sum, p) => sum + p.amount);
    final hasAmount = points.any((p) => p.amount > 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Tren Omset',
          trailing: hasAmount
              ? StatusChip(
                  label: 'Total ${_compactMoney(total)}',
                  tone: AppStatusTone.info,
                )
              : null,
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Card(
            key: const Key('dashboardTrendCard'),
            margin: const EdgeInsets.symmetric(vertical: 5),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
              child: hasAmount
                  ? _TrendBars(points: points)
                  : const Text('Belum ada omset pada periode ini.'),
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendBars extends StatelessWidget {
  const _TrendBars({required this.points});

  final List<DashboardTrendPoint> points;

  static const double _barAreaHeight = 108;
  static const double _slotWidth = 40;

  @override
  Widget build(BuildContext context) {
    final maxAmount = points.fold<double>(0, (m, p) => math.max(m, p.amount));
    final chartWidth = points.length * _slotWidth;
    return LayoutBuilder(
      builder: (context, constraints) {
        final row = Row(
          mainAxisSize: constraints.maxWidth >= chartWidth
              ? MainAxisSize.max
              : MainAxisSize.min,
          mainAxisAlignment: constraints.maxWidth >= chartWidth
              ? MainAxisAlignment.spaceAround
              : MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final point in points)
              SizedBox(
                width: _slotWidth,
                child: _TrendBar(
                  point: point,
                  maxAmount: maxAmount,
                  barAreaHeight: _barAreaHeight,
                  barWidth: 18,
                ),
              ),
          ],
        );
        if (constraints.maxWidth >= chartWidth) return row;
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SizedBox(width: chartWidth, child: row),
        );
      },
    );
  }
}

class _TrendBar extends StatelessWidget {
  const _TrendBar({
    required this.point,
    required this.maxAmount,
    required this.barAreaHeight,
    required this.barWidth,
  });

  final DashboardTrendPoint point;
  final double maxAmount;
  final double barAreaHeight;
  final double barWidth;

  @override
  Widget build(BuildContext context) {
    final ratio = maxAmount <= 0
        ? 0.0
        : (point.amount / maxAmount).clamp(0.0, 1.0).toDouble();
    final barHeight = point.amount <= 0
        ? 3.0
        : 8.0 + ratio * (barAreaHeight - 8.0);
    final date = point.date == null
        ? '-'
        : formatDate(point.date).substring(0, 5);
    return SizedBox(
      height: 14 + barAreaHeight + 4 + 16,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (point.amount <= 0)
            const SizedBox(height: 14)
          else
            SizedBox(
              height: 14,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  _compactMoney(point.amount),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w600,
                    color: AppTokens.primaryDark,
                  ),
                ),
              ),
            ),
          SizedBox(
            height: barAreaHeight,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Container(
                width: barWidth,
                height: barHeight,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: point.amount > 0
                        ? const [AppTokens.primary, AppTokens.primaryDark]
                        : const [AppTokens.borderSoft, AppTokens.borderSoft],
                  ),
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(4),
                    bottom: Radius.circular(2),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: 16,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                date,
                style: const TextStyle(
                  fontSize: 9.5,
                  color: AppTokens.textMuted,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentVisitsSection extends StatelessWidget {
  const _RecentVisitsSection({required this.visits});

  final List<SupervisionVisit> visits;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Kunjungan Terbaru',
          trailing: StatusChip(
            label: '${visits.length} kunjungan',
            tone: AppStatusTone.neutral,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 5),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < visits.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 12, endIndent: 12),
                  _RecentVisitTile(visit: visits[i]),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentVisitTile extends StatelessWidget {
  const _RecentVisitTile({required this.visit});

  final SupervisionVisit visit;

  @override
  Widget build(BuildContext context) {
    final title = visit.customerName ?? visit.customer ?? visit.name;
    final status = (visit.status ?? '').trim();
    final geoStatus = (visit.geoStatus ?? '').trim();
    return InkWell(
      onTap: () => context.push('/visit/${visit.name}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _IconBadge(
              icon: visit.hasOrder
                  ? Icons.shopping_cart_checkout
                  : Icons.place_outlined,
              tone: visit.hasOrder
                  ? AppStatusTone.success
                  : AppStatusTone.neutral,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.text,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      formatDateTime(visit.checkinTime),
                      if (visit.durationMinutes != null)
                        formatDurationMinutes(visit.durationMinutes),
                    ].join(' • '),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      if (status.isNotEmpty)
                        StatusChip(
                          label: status,
                          tone: _visitStatusTone(status),
                        ),
                      if (geoStatus.isNotEmpty)
                        StatusChip(
                          label: geoStatus,
                          tone: _geoStatusTone(geoStatus),
                        ),
                      StatusChip(
                        label: visit.hasOrder
                            ? 'Ada order'
                            : (visit.checkoutTime != null
                                  ? 'Tanpa order'
                                  : 'Belum order'),
                        tone: visit.hasOrder
                            ? AppStatusTone.success
                            : AppStatusTone.neutral,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Icon(
                Icons.chevron_right,
                size: 18,
                color: AppTokens.textSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RecentOrdersSection extends StatelessWidget {
  const _RecentOrdersSection({required this.orders});

  final List<RecentOrder> orders;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(
          title: 'Order Terbaru',
          trailing: StatusChip(
            label: '${orders.length} order',
            tone: AppStatusTone.neutral,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Card(
            margin: const EdgeInsets.symmetric(vertical: 5),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (var i = 0; i < orders.length; i++) ...[
                  if (i > 0)
                    const Divider(height: 1, indent: 12, endIndent: 12),
                  _RecentOrderTile(order: orders[i]),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _RecentOrderTile extends StatelessWidget {
  const _RecentOrderTile({required this.order});

  final RecentOrder order;

  @override
  Widget build(BuildContext context) {
    final workflow = (order.workflowState ?? '').trim();
    final status = (order.status ?? '').trim();
    final state = workflow.isNotEmpty
        ? workflow
        : (status.isNotEmpty ? status : '-');
    final meta = [
      order.name,
      if (order.transactionDate != null) formatDate(order.transactionDate),
    ].join(' • ');
    return InkWell(
      onTap: () => context.push('/order/${order.name}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _IconBadge(
              icon: Icons.receipt_long_outlined,
              tone: AppStatusTone.info,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    order.customerName ?? order.customer ?? order.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTokens.text,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        formatMoney(order.grandTotal, currency: order.currency),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.text,
                        ),
                      ),
                      StatusChip(label: state, tone: _orderStatusTone(state)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 6),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Icon(
                Icons.chevron_right,
                size: 18,
                color: AppTokens.textSubtle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon, this.tone = AppStatusTone.info});

  final IconData icon;
  final AppStatusTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tone.border),
      ),
      child: Icon(icon, size: 17, color: tone.foreground),
    );
  }
}

String _initials(String name) {
  final words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .toList();
  if (words.isEmpty) return '?';
  final first = words.first.substring(0, 1);
  if (words.length == 1) return first.toUpperCase();
  return (first + words[1].substring(0, 1)).toUpperCase();
}

String? _periodRangeLabel(PeriodRange period) {
  if (period.fromDate == null || period.toDate == null) return null;
  return '${formatDate(period.fromDate)} – ${formatDate(period.toDate)}';
}

String _compactMoney(num value) {
  final abs = value.abs();
  if (abs >= 1000000000) {
    return '${(value / 1000000000).toStringAsFixed(1).replaceAll('.', ',')} M';
  }
  if (abs >= 1000000) {
    return '${(value / 1000000).toStringAsFixed(1).replaceAll('.', ',')} jt';
  }
  if (abs >= 1000) return '${(value / 1000).toStringAsFixed(0)} rb';
  return value.toStringAsFixed(0);
}

AppStatusTone _achievementTone(double pct) {
  if (pct >= 100) return AppStatusTone.success;
  if (pct >= 50) return AppStatusTone.info;
  if (pct > 0) return AppStatusTone.warning;
  return AppStatusTone.neutral;
}

AppStatusTone _syncTone(String? status) {
  final value = (status ?? '').toLowerCase();
  if (value.contains('fail') || value.contains('error')) {
    return AppStatusTone.danger;
  }
  if (value.contains('conflict')) return AppStatusTone.orange;
  if (value.contains('success') ||
      value.contains('done') ||
      value.contains('complete')) {
    return AppStatusTone.success;
  }
  return AppStatusTone.info;
}

AppStatusTone _visitStatusTone(String? status) {
  final value = (status ?? '').toLowerCase();
  if (value.contains('complete') ||
      value.contains('selesai') ||
      value.contains('done')) {
    return AppStatusTone.success;
  }
  if (value.contains('cancel') || value.contains('reject')) {
    return AppStatusTone.danger;
  }
  if (value.contains('check') ||
      value.contains('active') ||
      value.contains('progress')) {
    return AppStatusTone.info;
  }
  return AppStatusTone.neutral;
}

AppStatusTone _geoStatusTone(String? status) {
  final value = (status ?? '').toLowerCase();
  if (value.contains('mock')) return AppStatusTone.danger;
  if (value.contains('outside') || value.contains('luar')) {
    return AppStatusTone.warning;
  }
  if (value.contains('valid') ||
      value.contains('inside') ||
      value.contains('within') ||
      value.contains('ok')) {
    return AppStatusTone.success;
  }
  return AppStatusTone.neutral;
}

AppStatusTone _orderStatusTone(String? status) {
  final value = (status ?? '').toLowerCase();
  if (value.contains('unpaid') ||
      value.contains('overdue') ||
      value.contains('pending') ||
      value.contains('progress') ||
      value.contains('approval')) {
    return AppStatusTone.warning;
  }
  if (value.contains('cancel') || value.contains('reject')) {
    return AppStatusTone.danger;
  }
  if (value.contains('paid') ||
      value.contains('complete') ||
      value.contains('done') ||
      value.contains('closed')) {
    return AppStatusTone.success;
  }
  if (value.contains('draft')) return AppStatusTone.neutral;
  return AppStatusTone.info;
}
