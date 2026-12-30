import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config_providers.dart';
import '../../core/geo/location_service.dart';
import '../../core/models/attendance.dart';
import '../sync/sync_controller.dart';
import 'attendance_providers.dart';
import 'attendance_repository.dart';

Future<AttendanceLog> performAttendance(
  WidgetRef ref, {
  required bool isCheckin,
}) async {
  final location = await ref.read(locationServiceProvider).currentPosition();
  final config = ref.read(sfaConfigProvider);
  if (location.isMocked && config.mockLocationAction == 'block') {
    throw const LocationException(
      'Mock location terdeteksi. Matikan aplikasi pemalsu lokasi.',
      code: 'mock_location',
    );
  }
  final deviceId = await ref.read(deviceIdProvider.future);
  final repo = ref.read(attendanceRepositoryProvider);
  final log = isCheckin
      ? await repo.checkin(location, deviceId)
      : await repo.checkout(location, deviceId);
  ref.invalidate(attendanceStatusProvider);
  ref.invalidate(attendanceHistoryProvider);
  await ref.read(syncControllerProvider.notifier).notifyLocalChange();
  return log;
}
