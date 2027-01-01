import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/geo/location_service.dart';
import '../../core/models/attendance.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';
import '../sync/sync_repository.dart';

const _statusCacheKey = 'attendance_status_cache';
const _historyCacheKey = 'attendance_history_cache';
const _pendingAttendanceStatuses = ['pending', 'failed', 'review'];

class AttendanceRepository {
  AttendanceRepository(this._api, this._sync, this._db, this._owner);

  final SfaApi _api;
  final SyncRepository _sync;
  final AppDatabase _db;
  final OwnerScope? _owner;

  Future<AttendanceStatus> status() async {
    final owner = _owner;
    AttendanceStatus? base;
    try {
      base = await _api.attendanceStatus();
      if (owner != null) {
        await _db.setKv(
          _statusCacheKey,
          jsonEncode(base.toJson()),
          owner: owner,
        );
      }
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      if (owner != null) {
        final raw = await _db.getKv(_statusCacheKey, owner: owner);
        if (raw != null && raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is Map) {
              base = AttendanceStatus.fromJson(
                Map<String, dynamic>.from(decoded),
              );
            }
          } catch (_) {}
        }
      }
      base ??= const AttendanceStatus(clockedIn: false);
    }
    if (owner == null) return base;
    final pending = await _pendingLogs(owner);
    if (pending.isEmpty) return base;

    final todayLogs = [...base.todayLogs];
    for (final log in pending) {
      if (!todayLogs.any((e) => e.name == log.name)) todayLogs.add(log);
    }
    todayLogs.sort((a, b) {
      final at = a.time;
      final bt = b.time;
      if (at == null && bt == null) return 0;
      if (at == null) return -1;
      if (bt == null) return 1;
      return at.compareTo(bt);
    });
    AttendanceLog latest = pending.last;
    final baseLast = base.lastLog;
    if (baseLast != null &&
        (baseLast.time != null) &&
        (latest.time == null || baseLast.time!.isAfter(latest.time!))) {
      latest = baseLast;
    }
    return AttendanceStatus(
      clockedIn: latest.isIn,
      employee: base.employee,
      lastLog: latest,
      todayLogs: todayLogs,
    );
  }

  Future<List<AttendanceLog>> _pendingLogs(OwnerScope owner) async {
    final entries = await _db.getOutboxEntries(
      owner: owner,
      statuses: _pendingAttendanceStatuses,
    );
    final logs = <AttendanceLog>[];
    for (final entry in entries) {
      if (entry.opType != 'attendance_checkin' &&
          entry.opType != 'attendance_checkout') {
        continue;
      }
      Map<String, dynamic> payload;
      try {
        payload = Map<String, dynamic>.from(
          jsonDecode(entry.payloadJson) as Map,
        );
      } catch (_) {
        payload = const {};
      }
      final rawTime = payload['device_time']?.toString();
      final time =
          DateTime.tryParse(rawTime ?? '')?.toLocal() ?? entry.createdAt;
      final lat = payload['latitude'];
      final lng = payload['longitude'];
      logs.add(
        AttendanceLog(
          name: entry.opUuid,
          logType: entry.opType == 'attendance_checkin' ? 'IN' : 'OUT',
          time: time,
          deviceId: payload['device_id']?.toString(),
          latitude: lat is num ? lat.toDouble() : null,
          longitude: lng is num ? lng.toDouble() : null,
        ),
      );
    }
    logs.sort((a, b) => (a.time ?? DateTime(0)).compareTo(b.time ?? DateTime(0)));
    return logs;
  }

  Future<AttendanceLog> checkin(
    DeviceLocation location,
    String deviceId, {
    required Uint8List photoBytes,
  }) => _submit(
    location,
    deviceId,
    opType: 'attendance_checkin',
    logType: 'IN',
    photoBytes: photoBytes,
    online: _api.attendanceCheckin,
  );

  Future<AttendanceLog> checkout(
    DeviceLocation location,
    String deviceId, {
    required Uint8List photoBytes,
  }) => _submit(
    location,
    deviceId,
    opType: 'attendance_checkout',
    logType: 'OUT',
    photoBytes: photoBytes,
    online: _api.attendanceCheckout,
  );

  Future<AttendanceLog> _submit(
    DeviceLocation location,
    String deviceId, {
    required String opType,
    required String logType,
    required Uint8List photoBytes,
    required Future<AttendanceLog> Function(Map<String, dynamic>) online,
  }) async {
    final uuid = const Uuid().v4();
    final basePayload = {
      ...location.toApiPayload(),
      'device_id': deviceId,
      'uuid': uuid,
    };
    final attachmentName = 'attendance_${opType}_$uuid.jpg';
    final localLog = AttendanceLog(
      name: uuid,
      logType: logType,
      time: location.timestamp,
      deviceId: deviceId,
      latitude: location.latitude,
      longitude: location.longitude,
    );
    String photoUrl;
    try {
      photoUrl = await _api.uploadPrivateFile(
        photoBytes,
        filename: attachmentName,
      );
    } on ApiException catch (e) {
      if (!e.isNetwork || _owner == null) rethrow;
      await _sync.enqueue(
        opType: opType,
        payload: basePayload,
        opUuid: uuid,
        photoBytes: photoBytes,
        attachmentName: attachmentName,
      );
      return localLog;
    }
    final payload = {...basePayload, 'photo': photoUrl};
    try {
      return await online(payload);
    } on ApiException catch (e) {
      if (!e.isNetwork || _owner == null) rethrow;
      await _sync.enqueue(opType: opType, payload: payload, opUuid: uuid);
      return localLog;
    }
  }

  Future<List<AttendanceLog>> history() async {
    final owner = _owner;
    try {
      final logs = await _api.attendanceHistory();
      if (owner != null) {
        await _db.setKv(
          _historyCacheKey,
          jsonEncode(logs.map((e) => e.toJson()).toList()),
          owner: owner,
        );
      }
      return logs;
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      if (owner != null) {
        final raw = await _db.getKv(_historyCacheKey, owner: owner);
        if (raw != null && raw.isNotEmpty) {
          try {
            final decoded = jsonDecode(raw);
            if (decoded is List) {
              return decoded
                  .whereType<Map>()
                  .map(
                    (e) => AttendanceLog.fromJson(Map<String, dynamic>.from(e)),
                  )
                  .toList();
            }
          } catch (_) {}
        }
      }
      rethrow;
    }
  }
}

final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => AttendanceRepository(
    ref.watch(sfaApiProvider),
    ref.watch(syncRepositoryProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(currentOwnerProvider),
  ),
);
