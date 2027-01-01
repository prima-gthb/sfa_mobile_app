import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/format.dart';
import '../../core/widgets/common.dart';
import 'attendance_providers.dart';
import 'attendance_widgets.dart';
import '../../core/theme/app_tokens.dart';

class AttendanceScreen extends ConsumerWidget {
  const AttendanceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(attendanceHistoryProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Absensi')),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(attendanceStatusProvider);
          ref.invalidate(attendanceHistoryProvider);
          await Future<void>.delayed(const Duration(milliseconds: 300));
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 12),
          children: [
            const AttendanceActionPanel(),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Text(
                'Riwayat Absensi',
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
            historyAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => ErrorView(
                message: error.toString(),
                onRetry: () => ref.invalidate(attendanceHistoryProvider),
              ),
              data: (logs) {
                if (logs.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Belum ada riwayat absensi.')),
                  );
                }
                return Column(
                  children: [
                    for (final log in logs)
                      ListTile(
                        leading: Icon(
                          log.isIn ? Icons.login : Icons.logout,
                          color: log.isIn ? AppTokens.success : AppTokens.warning,
                        ),
                        title: Text('${log.logType} • ${formatDateTime(log.time)}'),
                        subtitle: Text(
                          [
                            if (log.latitude != null && log.longitude != null)
                              '${log.latitude!.toStringAsFixed(5)}, ${log.longitude!.toStringAsFixed(5)}',
                            if (log.deviceId != null) 'Device: ${log.deviceId}',
                            if (log.outsideRadius) 'Di luar radius',
                          ].join(' • '),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
