import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'visit_providers.dart';

class VisitsScreen extends ConsumerWidget {
  const VisitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final visitsAsync = ref.watch(visitsProvider);
    return visitsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) => ErrorView(
        message: error.toString(),
        onRetry: () => ref.invalidate(visitsProvider),
      ),
      data: (result) => RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(visitsProvider);
          ref.invalidate(todayRouteProvider);
          await Future<void>.delayed(const Duration(milliseconds: 300));
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            if (result.fromCache)
              InfoBanner(
                text: 'Menampilkan cache — sinkron terakhir ${formatDateTime(result.syncedAt)}',
                icon: Icons.cloud_off_outlined,
              ),
            if (result.visits.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Belum ada kunjungan.')),
              ),
            for (final visit in result.visits)
              Card(
                child: ListTile(
                  onTap: () =>
                      context.push('/visit/${Uri.encodeComponent(visit.name)}'),
                  leading: CircleAvatar(
                    backgroundColor: visit.isCompleted
                        ? Colors.green.shade100
                        : visit.isCheckedIn
                            ? Colors.orange.shade100
                            : null,
                    child: Icon(
                      visit.isCompleted ? Icons.check : Icons.hourglass_top,
                      color: visit.isCompleted
                          ? Colors.green.shade800
                          : Colors.orange.shade800,
                    ),
                  ),
                  title: Text(visit.customerName ?? visit.customer ?? visit.name),
                  subtitle: Text(
                    [
                      formatDateTime(visit.checkinTime),
                      if (visit.isCompleted && visit.durationMinutes != null)
                        formatDurationMinutes(visit.durationMinutes),
                      if (visit.isCompleted)
                        visit.hasOrder
                            ? 'Ada order'
                            : (visit.noOrderReason ?? 'Tidak ada order'),
                    ].join(' • '),
                  ),
                  trailing: StatusChip(
                    label: visit.status ?? '-',
                    color: visit.isCompleted ? Colors.green : Colors.orange,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
