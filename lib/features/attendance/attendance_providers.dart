import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/attendance.dart';
import 'attendance_repository.dart';

final attendanceStatusProvider =
    FutureProvider.autoDispose<AttendanceStatus>((ref) {
  return ref.watch(attendanceRepositoryProvider).status();
});

final attendanceHistoryProvider =
    FutureProvider.autoDispose<List<AttendanceLog>>((ref) {
  return ref.watch(attendanceRepositoryProvider).history();
});
