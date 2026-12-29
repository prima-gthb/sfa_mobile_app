import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/geo/location_service.dart';
import '../../core/models/attendance.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';

class AttendanceRepository {
  AttendanceRepository(this._api);

  final SfaApi _api;

  Future<AttendanceStatus> status() async =>
      await _api.attendanceStatus();

  Future<AttendanceLog> checkin(DeviceLocation location, String deviceId) async {
    final payload = {
      ...location.toApiPayload(),
      'device_id': deviceId,
    };
    return await _api.attendanceCheckin(payload);
  }

  Future<AttendanceLog> checkout(DeviceLocation location, String deviceId) async {
    final payload = {
      ...location.toApiPayload(),
      'device_id': deviceId,
    };
    return await _api.attendanceCheckout(payload);
  }

  Future<List<AttendanceLog>> history() async =>
      await _api.attendanceHistory();
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepository(ref.watch(sfaApiProvider)),
);
