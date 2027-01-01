import '../utils/json_utils.dart';

class AttendanceLog {
  const AttendanceLog({
    required this.name,
    required this.logType,
    this.time,
    this.deviceId,
    this.latitude,
    this.longitude,
    this.outsideRadius = false,
  });

  final String name;
  final String logType;
  final DateTime? time;
  final String? deviceId;
  final double? latitude;
  final double? longitude;
  final bool outsideRadius;

  bool get isIn => logType == 'IN';

  factory AttendanceLog.fromJson(Map<String, dynamic> json) => AttendanceLog(
        name: asString(json['name']) ?? '',
        logType: asString(json['log_type']) ?? '',
        time: asDateTime(json['time']),
        deviceId: asString(json['device_id']),
        latitude: asDouble(json['latitude']),
        longitude: asDouble(json['longitude']),
        outsideRadius: asBool(
          json['custom_sfa_outside_radius'] ?? json['outside_radius'],
        ),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'log_type': logType,
        'time': time?.toIso8601String(),
        'device_id': deviceId,
        'latitude': latitude,
        'longitude': longitude,
        'outside_radius': outsideRadius,
      };
}

class AttendanceStatus {
  const AttendanceStatus({
    required this.clockedIn,
    this.employee,
    this.lastLog,
    this.todayLogs = const [],
  });

  final bool clockedIn;
  final String? employee;
  final AttendanceLog? lastLog;
  final List<AttendanceLog> todayLogs;

  factory AttendanceStatus.fromJson(Map<String, dynamic> json) {
    final employeeRaw = json['employee'];
    String? employeeName;
    if (employeeRaw is Map) {
      employeeName = asString(asMap(employeeRaw)['name']);
    } else {
      employeeName = asString(employeeRaw);
    }
    final lastRaw = json['last_log'];
    return AttendanceStatus(
      clockedIn: asBool(json['clocked_in']),
      employee: employeeName,
      lastLog: lastRaw is Map ? AttendanceLog.fromJson(asMap(lastRaw)) : null,
      todayLogs: asList(json['today_logs'])
          .map((e) => AttendanceLog.fromJson(asMap(e)))
          .toList(),
    );
  }

  Map<String, dynamic> toJson() => {
        'clocked_in': clockedIn,
        'employee': employee,
        'last_log': lastLog?.toJson(),
        'today_logs': todayLogs.map((e) => e.toJson()).toList(),
      };
}
