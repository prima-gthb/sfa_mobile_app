import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config_providers.dart';
import '../../core/models/user_profile.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import '../attendance/attendance_providers.dart';
import '../attendance/attendance_widgets.dart';
import '../orders/orders_screen.dart';
import '../outlets/outlets_screen.dart';
import '../profile/profile_screen.dart';
import '../sync/sync_controller.dart';
import '../visits/visit_providers.dart';
import '../visits/visits_screen.dart';

class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({super.key});

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  int _index = 0;

  static const _titles = ['Hari Ini', 'Outlet', 'Kunjungan', 'Order', 'Profil'];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(syncControllerProvider.notifier).syncNow();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_index])),
      floatingActionButton: _index == 1
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/outlet-new'),
              icon: const Icon(Icons.add_business_outlined),
              label: const Text('Outlet Baru'),
            )
          : null,
      body: IndexedStack(
        index: _index,
        children: [
          const HomeTab(),
          const OutletsScreen(),
          const VisitsScreen(),
          const OrdersScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppTokens.surface,
          border: Border(top: BorderSide(color: AppTokens.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.today_outlined),
              selectedIcon: Icon(Icons.today),
              label: 'Hari Ini',
            ),
            NavigationDestination(
              icon: Icon(Icons.storefront_outlined),
              selectedIcon: Icon(Icons.storefront),
              label: 'Outlet',
            ),
            NavigationDestination(
              icon: Icon(Icons.place_outlined),
              selectedIcon: Icon(Icons.place),
              label: 'Kunjungan',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Order',
            ),
            NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil',
            ),
          ],
        ),
      ),
    );
  }
}

class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(userProfileProvider);
    final theme = Theme.of(context);
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(attendanceStatusProvider);
        ref.invalidate(todayRouteProvider);
        await Future<void>.delayed(const Duration(milliseconds: 300));
      },
      child: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${profile?.fullName ?? 'Salesman'}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (profile?.salesPerson != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'Sales Person: ${profile!.salesPerson}'
                      '${profile.company != null ? ' • ${profile.company}' : ''}',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
              ],
            ),
          ),
          const _ActiveVisitCard(),
          const AttendanceActionPanel(),
          const _TodayRouteSection(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              'Menu',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          _HomeMenuGrid(profile: profile),
        ],
      ),
    );
  }
}

class _ActiveVisitCard extends ConsumerWidget {
  const _ActiveVisitCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activeAsync = ref.watch(activeVisitProvider);
    return activeAsync.maybeWhen(
      data: (visit) {
        if (visit == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
          child: Container(
            key: const Key('activeVisitCard'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppTokens.primarySoft,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: AppTokens.primaryBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: AppTokens.primarySoftStrong,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppTokens.primaryBorder),
                  ),
                  child: const Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: AppTokens.primaryDark,
                  ),
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kunjungan aktif: ${visit.customerName ?? visit.customer ?? visit.name}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppTokens.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          'Check-in ${formatDateTime(visit.checkinTime)}',
                          visit.status ?? 'Checked In',
                        ].join(' • '),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  key: const Key('activeVisitCheckoutButton'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: () =>
                      context.push('/visit/${Uri.encodeComponent(visit.name)}'),
                  child: const Text('Check-out'),
                ),
              ],
            ),
          ),
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _HomeMenuGrid extends StatelessWidget {
  const _HomeMenuGrid({required this.profile});

  final UserProfile? profile;

  @override
  Widget build(BuildContext context) {
    final items = <({String label, IconData icon, VoidCallback onTap})>[
      (
        label: 'Outlet Baru',
        icon: Icons.add_business_outlined,
        onTap: () => context.push('/outlet-new'),
      ),
      (
        label: 'Pengajuan Saya',
        icon: Icons.fact_check_outlined,
        onTap: () => context.push('/submissions'),
      ),
      (
        label: 'Cek Stok',
        icon: Icons.inventory_2_outlined,
        onTap: () => context.push('/stock'),
      ),
      (
        label: 'Dashboard',
        icon: Icons.insights_outlined,
        onTap: () => context.push('/dashboard'),
      ),
      (
        label: 'Penagihan',
        icon: Icons.request_quote_outlined,
        onTap: () => context.push('/billing'),
      ),
      (
        label: 'Biaya',
        icon: Icons.payments_outlined,
        onTap: () => context.push('/expense'),
      ),
      if (profile?.isCanvasser ?? false)
        (
          label: 'Canvass',
          icon: Icons.local_shipping_outlined,
          onTap: () => context.push('/canvass'),
        ),
      if (profile?.isStockUser ?? false)
        (
          label: 'Muat Stok',
          icon: Icons.add_box_outlined,
          onTap: () => context.push('/canvass-stock'),
        ),
    ];
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final int columns;
        if (textScale >= 1.5) {
          columns = 2;
        } else if (width >= 1200) {
          columns = 6;
        } else if (width >= 1000) {
          columns = 5;
        } else if (width >= 840) {
          columns = 4;
        } else {
          columns = 3;
        }
        final tileHeight = textScale >= 1.5 ? 112.0 : 94.0;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: items.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: tileHeight,
            ),
            itemBuilder: (context, index) {
              final item = items[index];
              return Card(
                margin: EdgeInsets.zero,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppTokens.radiusCard),
                  onTap: item.onTap,
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(item.icon, size: 23, color: AppTokens.textMuted),
                        const SizedBox(height: 6),
                        Flexible(
                          child: Text(
                            item.label,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: AppTokens.text,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

class _TodayRouteSection extends ConsumerWidget {
  const _TodayRouteSection();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final routeAsync = ref.watch(todayRouteProvider);
    return routeAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (error, _) => ErrorView(
        message: error.toString(),
        onRetry: () => ref.invalidate(todayRouteProvider),
      ),
      data: (route) {
        if (!route.hasPlan) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Belum ada rute dipublikasikan untuk hari ini.'),
            ),
          );
        }
        if (route.stops.isEmpty) {
          return const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('Tidak ada stop rute untuk hari ini.'),
            ),
          );
        }
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  StatusChip(
                    label:
                        '${route.routePlan?.name ?? '-'} • Minggu ${route.routePlan?.weekOfMonth ?? '-'}',
                  ),
                  Text(
                    '${route.stops.length} stop',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            for (final stop in route.stops)
              Card(
                child: ListTile(
                  onTap: () => context.push(
                    '/outlet/${Uri.encodeComponent(stop.customer)}',
                  ),
                  leading: CircleAvatar(child: Text('${stop.sequence}')),
                  title: Text(stop.customerName),
                  subtitle: Text(
                    [
                      if (stop.visit == null) 'Belum dikunjungi',
                      if (stop.visit?.isCheckedIn ?? false) 'Sedang dikunjungi',
                      if (stop.visit?.isCompleted ?? false) 'Kunjungan selesai',
                      if (stop.distanceFromPrevKm != null)
                        '${formatDistanceKm(stop.distanceFromPrevKm)} dari stop sebelumnya',
                    ].join(' • '),
                  ),
                  trailing: stop.hasActiveVisit
                      ? FilledButton.tonal(
                          onPressed: () =>
                              context.push('/visit/${stop.visit!.name}'),
                          child: const Text('Lanjutkan'),
                        )
                      : stop.hasCompletedVisit
                      ? const Icon(Icons.check_circle, color: AppTokens.success)
                      : FilledButton(
                          onPressed: () => context.push(
                            '/checkin/${Uri.encodeComponent(stop.customer)}',
                            extra: stop.name,
                          ),
                          child: const Text('Check-in'),
                        ),
                ),
              ),
          ],
        );
      },
    );
  }
}
