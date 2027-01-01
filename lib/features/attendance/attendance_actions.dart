import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config_providers.dart';
import '../../core/geo/location_service.dart';
import '../../core/media/photo_service.dart';
import '../../core/models/attendance.dart';
import '../sync/sync_controller.dart';
import 'attendance_providers.dart';
import 'attendance_repository.dart';

class AttendanceException implements Exception {
  const AttendanceException(this.message);
  final String message;

  @override
  String toString() => message;
}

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
  final bytes = await ref.read(photoServiceProvider).takePhoto(frontCamera: true);
  if (bytes == null || bytes.isEmpty) {
    throw const AttendanceException('Selfie absensi wajib diambil.');
  }
  final profile = ref.read(userProfileProvider);
  final stamped = addWatermarkToJpeg(
    bytes,
    WatermarkInfo(
      kind: isCheckin ? 'ABSEN MASUK' : 'ABSEN PULANG',
      outletName: profile?.employeeNameDisplay ?? profile?.fullName ?? 'Absensi',
      latitude: location.latitude,
      longitude: location.longitude,
      accuracy: location.accuracy,
      time: DateTime.now(),
    ).toLines(),
  );
  final deviceId = await ref.read(deviceIdProvider.future);
  final repo = ref.read(attendanceRepositoryProvider);
  final log = isCheckin
      ? await repo.checkin(location, deviceId, photoBytes: stamped)
      : await repo.checkout(location, deviceId, photoBytes: stamped);
  ref.invalidate(attendanceStatusProvider);
  ref.invalidate(attendanceHistoryProvider);
  await ref.read(syncControllerProvider.notifier).notifyLocalChange();
  return log;
}
