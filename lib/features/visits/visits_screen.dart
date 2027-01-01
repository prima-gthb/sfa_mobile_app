import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_tokens.dart';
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
                tone: AppStatusTone.warning,
              ),
            if (result.visits.isEmpty)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: Text('Belum ada kunjungan.')),
              ),
            for (final visit in result.visits)
              Builder(
                builder: (context) {
                  final tone = visit.isCompleted
                      ? AppStatusTone.success
                      : visit.isCheckedIn
                      ? AppStatusTone.info
                      : AppStatusTone.neutral;
                  return Card(
                    margin: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 4,
                    ),
                    child: ListTile(
                      onTap: () => context.push(
                        '/visit/${Uri.encodeComponent(visit.name)}',
                      ),
                      leading: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: tone.background,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: tone.border),
                        ),
                        child: Icon(
                          visit.isCompleted
                              ? Icons.check
                              : visit.isCheckedIn
                              ? Icons.place_outlined
                              : Icons.hourglass_top,
                          size: 18,
                          color: tone.foreground,
                        ),
                      ),
                      title: Text(
                        visit.customerName ?? visit.customer ?? visit.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        [
                          formatDateTime(visit.checkinTime),
                          if (visit.isCompleted &&
                              visit.durationMinutes != null)
                            formatDurationMinutes(visit.durationMinutes),
                          if (visit.isCompleted)
                            visit.hasOrder
                                ? 'Ada order'
                                : (visit.noOrderReason ?? 'Tidak ada order'),
                        ].join(' • '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: StatusChip(
                        label: visit.status ?? '-',
                        tone: tone,
                      ),
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}
