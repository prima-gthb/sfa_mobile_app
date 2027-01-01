import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config_providers.dart';
import '../../core/geo/location_service.dart';
import '../../core/models/attendance.dart';
import '../../core/network/api_exception.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/format.dart';
import '../location/location_consent_card.dart';
import 'attendance_actions.dart';
import 'attendance_providers.dart';

class AttendanceActionPanel extends ConsumerStatefulWidget {
  const AttendanceActionPanel({super.key});

  @override
  ConsumerState<AttendanceActionPanel> createState() =>
      _AttendanceActionPanelState();
}

class _AttendanceActionPanelState extends ConsumerState<AttendanceActionPanel> {
  bool _busy = false;

  Future<void> _submit({required bool isCheckin}) async {
    setState(() => _busy = true);
    try {
      final log = await performAttendance(ref, isCheckin: isCheckin);
      if (!mounted) return;
      final base =
          '${isCheckin ? 'Absen masuk' : 'Absen pulang'} tercatat pukul ${formatTime(log.time)}';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            log.outsideRadius
                ? '$base. Peringatan: absensi di luar radius lokasi kerja.'
                : base,
          ),
          backgroundColor: log.outsideRadius ? AppTokens.warning : null,
        ),
      );
    } on AttendanceException catch (e) {
      _showError(e.message);
    } on LocationException catch (e) {
      _showError(e.message);
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (e) {
      _showError(e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: AppTokens.danger),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(attendanceStatusProvider);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: statusAsync.when(
          loading: () => const Row(
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 12),
              Expanded(child: Text('Memuat status absensi...')),
            ],
          ),
          error: (error, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Status absensi gagal dimuat: $error'),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => ref.invalidate(attendanceStatusProvider),
                icon: const Icon(Icons.refresh),
                label: const Text('Muat ulang'),
              ),
            ],
          ),
          data: (status) => _buildData(context, status),
        ),
      ),
    );
  }

  Widget _buildData(BuildContext context, AttendanceStatus status) {
    final config = ref.watch(sfaConfigProvider);
    final last = status.lastLog;
    final subtitle = status.clockedIn
        ? 'Sudah absen masuk${last != null ? ' pukul ${formatTime(last.time)}' : ''}'
        : last != null
            ? 'Absensi terakhir ${last.logType} pukul ${formatTime(last.time)}'
            : 'Belum ada absensi hari ini';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: status.clockedIn
                    ? AppTokens.successSoft
                    : AppTokens.neutralSoft,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: status.clockedIn
                      ? AppTokens.successBorder
                      : AppTokens.border,
                ),
              ),
              child: Icon(
                status.clockedIn
                    ? Icons.how_to_reg
                    : Icons.person_pin_circle_outlined,
                size: 18,
                color: status.clockedIn
                    ? AppTokens.success
                    : AppTokens.textMuted,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    status.clockedIn ? 'Sedang Bekerja' : 'Belum Absen Masuk',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          'Selfie dengan watermark wajib diambil saat absen.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: status.clockedIn
              ? OutlinedButton.icon(
                  onPressed: _busy ? null : () => _submit(isCheckin: false),
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.logout),
                  label: const Text('Absen Pulang'),
                )
              : FilledButton.icon(
                  onPressed: _busy ? null : () => _submit(isCheckin: true),
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.login),
                  label: const Text('Absen Masuk'),
                ),
        ),
        if (config.locationTrackingEnabled || config.requireLocationConsent)
          const LocationConsentCard(),
      ],
    );
  }
}
