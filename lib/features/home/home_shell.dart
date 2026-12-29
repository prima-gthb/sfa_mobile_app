import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/config_providers.dart';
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
          HomeTab(
            onOpenOutlets: () => setState(() => _index = 1),
            onOpenOrders: () => setState(() => _index = 3),
          ),
          const OutletsScreen(),
          const VisitsScreen(),
          const OrdersScreen(),
          const ProfileScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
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
    );
  }
}

class HomeTab extends ConsumerWidget {
  const HomeTab({
    super.key,
    required this.onOpenOutlets,
    required this.onOpenOrders,
  });

  final VoidCallback onOpenOutlets;
  final VoidCallback onOpenOrders;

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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, ${profile?.fullName ?? 'Salesman'}',
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (profile?.salesPerson != null)
                  Text(
                    'Sales Person: ${profile!.salesPerson}'
                    '${profile.company != null ? ' • ${profile.company}' : ''}',
                    style: theme.textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          const AttendanceActionPanel(),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => context.push('/outlet-new'),
                  icon: const Icon(Icons.add_business_outlined),
                  label: const Text('Outlet Baru'),
                ),
                OutlinedButton.icon(
                  onPressed: onOpenOutlets,
                  icon: const Icon(Icons.storefront_outlined),
                  label: const Text('Cari Outlet'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/attendance'),
                  icon: const Icon(Icons.how_to_reg_outlined),
                  label: const Text('Absensi'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/stock'),
                  icon: const Icon(Icons.inventory_2_outlined),
                  label: const Text('Cek Stok'),
                ),
                FilledButton.tonalIcon(
                  onPressed: onOpenOrders,
                  icon: const Icon(Icons.receipt_long_outlined),
                  label: const Text('Order'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/dashboard'),
                  icon: const Icon(Icons.insights_outlined),
                  label: const Text('Dashboard'),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/billing'),
                  icon: const Icon(Icons.request_quote_outlined),
                  label: const Text('Penagihan'),
                ),
                if (profile?.isSalesManager ?? false)
                  OutlinedButton.icon(
                    onPressed: () => context.push('/supervision'),
                    icon: const Icon(Icons.supervisor_account_outlined),
                    label: const Text('Supervisi'),
                  ),
                if (profile?.isCanvasser ?? false)
                  FilledButton.tonalIcon(
                    onPressed: () => context.push('/canvass'),
                    icon: const Icon(Icons.local_shipping_outlined),
                    label: const Text('Canvass'),
                  ),
                if (profile?.isStockUser ?? false)
                  OutlinedButton.icon(
                    onPressed: () => context.push('/canvass-stock'),
                    icon: const Icon(Icons.inventory_2_outlined),
                    label: const Text('Muat Stok'),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Rute Hari Ini',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onOpenOutlets,
                  child: const Text('Semua outlet'),
                ),
              ],
            ),
          ),
          const _TodayRouteSection(),
        ],
      ),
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
              child: Row(
                children: [
                  StatusChip(
                    label: '${route.routePlan?.name ?? '-'} • Minggu ${route.routePlan?.weekOfMonth ?? '-'}',
                  ),
                  const SizedBox(width: 8),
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
                          onPressed: () => context.push('/visit/${stop.visit!.name}'),
                          child: const Text('Lanjutkan'),
                        )
                      : stop.hasCompletedVisit
                          ? const Icon(Icons.check_circle, color: Colors.green)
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
