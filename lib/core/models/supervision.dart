import '../utils/json_utils.dart';

class PeriodRange {
  const PeriodRange({required this.period, required this.fromDate, required this.toDate});

  final String period;
  final DateTime? fromDate;
  final DateTime? toDate;

  factory PeriodRange.fromJson(Map<String, dynamic> json) => PeriodRange(
        period: asString(json['period']) ?? 'day',
        fromDate: asDateTime(json['from_date']),
        toDate: asDateTime(json['to_date']),
      );
}

class AttendanceBrief {
  const AttendanceBrief({
    this.clockedIn = false,
    this.lastLogType,
    this.lastLogTime,
    this.todayIn,
    this.todayOut,
    this.todayLogs = 0,
    this.mockToday = false,
  });

  final bool clockedIn;
  final String? lastLogType;
  final DateTime? lastLogTime;
  final DateTime? todayIn;
  final DateTime? todayOut;
  final int todayLogs;
  final bool mockToday;

  factory AttendanceBrief.fromJson(Map<String, dynamic> json) => AttendanceBrief(
        clockedIn: asBool(json['clocked_in']),
        lastLogType: asString(json['last_log_type']),
        lastLogTime: asDateTime(json['last_log_time']),
        todayIn: asDateTime(json['today_in']),
        todayOut: asDateTime(json['today_out']),
        todayLogs: asInt(json['today_logs']) ?? 0,
        mockToday: asBool(json['mock_today']),
      );
}

class LocationPoint {
  const LocationPoint({
    required this.name,
    this.recordedAt,
    this.latitude,
    this.longitude,
    this.accuracy,
    this.speed,
    this.isMockLocation = false,
    this.batteryLevel,
    this.deviceId,
  });

  final String name;
  final DateTime? recordedAt;
  final double? latitude;
  final double? longitude;
  final double? accuracy;
  final double? speed;
  final bool isMockLocation;
  final int? batteryLevel;
  final String? deviceId;

  factory LocationPoint.fromJson(Map<String, dynamic> json) => LocationPoint(
        name: asString(json['name']) ?? '',
        recordedAt: asDateTime(json['recorded_at']),
        latitude: asDouble(json['latitude']),
        longitude: asDouble(json['longitude']),
        accuracy: asDouble(json['accuracy']),
        speed: asDouble(json['speed']),
        isMockLocation: asBool(json['is_mock_location']),
        batteryLevel: asInt(json['battery_level']),
        deviceId: asString(json['device_id']),
      );
}

class SyncSummary {
  const SyncSummary({
    required this.name,
    this.syncType,
    this.status,
    this.startedAt,
    this.finishedAt,
    this.deviceId,
    this.appVersion,
    this.totalRecords = 0,
    this.failedRecords = 0,
    this.conflicts = 0,
    this.errorMessage,
  });

  final String name;
  final String? syncType;
  final String? status;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final String? deviceId;
  final String? appVersion;
  final int totalRecords;
  final int failedRecords;
  final int conflicts;
  final String? errorMessage;

  factory SyncSummary.fromJson(Map<String, dynamic> json) => SyncSummary(
        name: asString(json['name']) ?? '',
        syncType: asString(json['sync_type']),
        status: asString(json['status']),
        startedAt: asDateTime(json['started_at']),
        finishedAt: asDateTime(json['finished_at']),
        deviceId: asString(json['device_id']),
        appVersion: asString(json['app_version']),
        totalRecords: asInt(json['total_records']) ?? 0,
        failedRecords: asInt(json['failed_records']) ?? 0,
        conflicts: asInt(json['conflicts']) ?? 0,
        errorMessage: asString(json['error_message']),
      );
}

class CallMetrics {
  const CallMetrics({
    this.targetCalls = 0,
    this.totalCalls = 0,
    this.additionalCalls = 0,
    this.effectiveCalls = 0,
    this.strikeRate = 0,
  });

  final int targetCalls;
  final int totalCalls;
  final int additionalCalls;
  final int effectiveCalls;
  final double strikeRate;

  factory CallMetrics.fromJson(Map<String, dynamic> json) => CallMetrics(
        targetCalls: asInt(json['target_calls']) ?? 0,
        totalCalls: asInt(json['total_calls']) ?? 0,
        additionalCalls: asInt(json['additional_calls']) ?? 0,
        effectiveCalls: asInt(json['effective_calls']) ?? 0,
        strikeRate: asDouble(json['strike_rate']) ?? 0,
      );
}

class SalesSummaryRow {
  const SalesSummaryRow({
    required this.salesPerson,
    this.salesPersonName,
    this.employee,
    this.employeeName,
    this.user,
    this.company,
    this.targetAmount = 0,
    this.actualAmount = 0,
    this.salesInvoiceAmount = 0,
    this.orderUnbilledAmount = 0,
    this.achievementPct = 0,
    this.outstandingAmount = 0,
    this.targetCalls = 0,
    this.totalCalls = 0,
    this.additionalCalls = 0,
    this.effectiveCalls = 0,
    this.strikeRate = 0,
    this.completedVisits = 0,
    this.clockedIn = false,
    this.clockedInLabel,
    this.lastCheckin,
    this.consentGiven = false,
    this.lastLocation,
    this.lastSync,
    this.attendance,
  });

  final String salesPerson;
  final String? salesPersonName;
  final String? employee;
  final String? employeeName;
  final String? user;
  final String? company;
  final double targetAmount;
  final double actualAmount;
  final double salesInvoiceAmount;
  final double orderUnbilledAmount;
  final double achievementPct;
  final double outstandingAmount;
  final int targetCalls;
  final int totalCalls;
  final int additionalCalls;
  final int effectiveCalls;
  final double strikeRate;
  final int completedVisits;
  final bool clockedIn;
  final String? clockedInLabel;
  final DateTime? lastCheckin;
  final bool consentGiven;
  final LocationPoint? lastLocation;
  final SyncSummary? lastSync;
  final AttendanceBrief? attendance;

  String get displayName => salesPersonName ?? salesPerson;

  factory SalesSummaryRow.fromJson(Map<String, dynamic> json) => SalesSummaryRow(
        salesPerson: asString(json['sales_person']) ?? '',
        salesPersonName: asString(json['sales_person_name']),
        employee: asString(json['employee']),
        employeeName: asString(json['employee_name']),
        user: asString(json['user']),
        company: asString(json['company']),
        targetAmount: asDouble(json['target_amount']) ?? 0,
        actualAmount: asDouble(json['actual_amount']) ?? 0,
        salesInvoiceAmount: asDouble(json['sales_invoice_amount']) ?? 0,
        orderUnbilledAmount: asDouble(json['order_unbilled_amount']) ?? 0,
        achievementPct: asDouble(json['achievement_pct']) ?? 0,
        outstandingAmount: asDouble(json['outstanding_amount']) ?? 0,
        targetCalls: asInt(json['target_calls']) ?? 0,
        totalCalls: asInt(json['total_calls']) ?? 0,
        additionalCalls: asInt(json['additional_calls']) ?? 0,
        effectiveCalls: asInt(json['effective_calls']) ?? 0,
        strikeRate: asDouble(json['strike_rate']) ?? 0,
        completedVisits: asInt(json['completed_visits']) ?? 0,
        clockedIn: asBool(json['clocked_in']),
        clockedInLabel: asString(json['clocked_in_label']),
        lastCheckin: asDateTime(json['last_checkin']),
        consentGiven: asBool(json['consent_given']),
        lastLocation: json['last_location'] is Map
            ? LocationPoint.fromJson(asMap(json['last_location']))
            : null,
        lastSync: json['last_sync'] is Map ? SyncSummary.fromJson(asMap(json['last_sync'])) : null,
        attendance: json['attendance'] is Map
            ? AttendanceBrief.fromJson(asMap(json['attendance']))
            : null,
      );
}

class SummaryTotals {
  const SummaryTotals({
    this.targetAmount = 0,
    this.actualAmount = 0,
    this.salesInvoiceAmount = 0,
    this.orderUnbilledAmount = 0,
    this.outstandingAmount = 0,
    this.targetCalls = 0,
    this.totalCalls = 0,
    this.additionalCalls = 0,
    this.effectiveCalls = 0,
    this.completedVisits = 0,
    this.achievementPct = 0,
    this.strikeRate = 0,
  });

  final double targetAmount;
  final double actualAmount;
  final double salesInvoiceAmount;
  final double orderUnbilledAmount;
  final double outstandingAmount;
  final int targetCalls;
  final int totalCalls;
  final int additionalCalls;
  final int effectiveCalls;
  final int completedVisits;
  final double achievementPct;
  final double strikeRate;

  factory SummaryTotals.fromJson(Map<String, dynamic> json) => SummaryTotals(
        targetAmount: asDouble(json['target_amount']) ?? 0,
        actualAmount: asDouble(json['actual_amount']) ?? 0,
        salesInvoiceAmount: asDouble(json['sales_invoice_amount']) ?? 0,
        orderUnbilledAmount: asDouble(json['order_unbilled_amount']) ?? 0,
        outstandingAmount: asDouble(json['outstanding_amount']) ?? 0,
        targetCalls: asInt(json['target_calls']) ?? 0,
        totalCalls: asInt(json['total_calls']) ?? 0,
        additionalCalls: asInt(json['additional_calls']) ?? 0,
        effectiveCalls: asInt(json['effective_calls']) ?? 0,
        completedVisits: asInt(json['completed_visits']) ?? 0,
        achievementPct: asDouble(json['achievement_pct']) ?? 0,
        strikeRate: asDouble(json['strike_rate']) ?? 0,
      );
}

class SupervisionSummary {
  const SupervisionSummary({
    required this.period,
    this.rows = const [],
    this.totals = const SummaryTotals(),
    this.serverTime,
  });

  final PeriodRange period;
  final List<SalesSummaryRow> rows;
  final SummaryTotals totals;
  final DateTime? serverTime;

  factory SupervisionSummary.fromJson(Map<String, dynamic> json) => SupervisionSummary(
        period: PeriodRange.fromJson(asMap(json['period'])),
        rows: asList(json['rows']).map((e) => SalesSummaryRow.fromJson(asMap(e))).toList(),
        totals: SummaryTotals.fromJson(asMap(json['totals'])),
        serverTime: asDateTime(json['server_time']),
      );
}

class SupervisionVisit {
  const SupervisionVisit({
    required this.name,
    this.customer,
    this.customerName,
    this.salesPerson,
    this.status,
    this.checkinTime,
    this.checkoutTime,
    this.geoStatus,
    this.checkinDistanceM,
    this.checkinIsMock = false,
    this.gpsStatus,
    this.durationMinutes,
    this.hasOrder = false,
    this.noOrderReason,
    this.salesOrder,
    this.salesInvoice,
  });

  final String name;
  final String? customer;
  final String? customerName;
  final String? salesPerson;
  final String? status;
  final DateTime? checkinTime;
  final DateTime? checkoutTime;
  final String? geoStatus;
  final double? checkinDistanceM;
  final bool checkinIsMock;
  final String? gpsStatus;
  final int? durationMinutes;
  final bool hasOrder;
  final String? noOrderReason;
  final String? salesOrder;
  final String? salesInvoice;

  factory SupervisionVisit.fromJson(Map<String, dynamic> json) => SupervisionVisit(
        name: asString(json['name']) ?? '',
        customer: asString(json['customer']),
        customerName: asString(json['customer_name']),
        salesPerson: asString(json['sales_person']),
        status: asString(json['status']),
        checkinTime: asDateTime(json['checkin_time']),
        checkoutTime: asDateTime(json['checkout_time']),
        geoStatus: asString(json['geo_status']),
        checkinDistanceM: asDouble(json['checkin_distance_m']),
        checkinIsMock: asBool(json['checkin_is_mock']),
        gpsStatus: asString(json['gps_status']),
        durationMinutes: asInt(json['duration_minutes']),
        hasOrder: asBool(json['has_order']),
        noOrderReason: asString(json['no_order_reason']),
        salesOrder: asString(json['sales_order']),
        salesInvoice: asString(json['sales_invoice']),
      );
}

class TeamMember {
  const TeamMember({
    required this.salesPerson,
    this.salesPersonName,
    this.employee,
    this.employeeName,
    this.user,
    this.clockedIn = false,
    this.attendance,
    this.consentGiven = false,
    this.lastLocation,
    this.lastSync,
    this.todayVisitsCount = 0,
    this.lastVisit,
  });

  final String salesPerson;
  final String? salesPersonName;
  final String? employee;
  final String? employeeName;
  final String? user;
  final bool clockedIn;
  final AttendanceBrief? attendance;
  final bool consentGiven;
  final LocationPoint? lastLocation;
  final SyncSummary? lastSync;
  final int todayVisitsCount;
  final SupervisionVisit? lastVisit;

  String get displayName => salesPersonName ?? salesPerson;

  factory TeamMember.fromJson(Map<String, dynamic> json) => TeamMember(
        salesPerson: asString(json['sales_person']) ?? '',
        salesPersonName: asString(json['sales_person_name']),
        employee: asString(json['employee']),
        employeeName: asString(json['employee_name']),
        user: asString(json['user']),
        clockedIn: asBool(json['clocked_in']),
        attendance: json['attendance'] is Map
            ? AttendanceBrief.fromJson(asMap(json['attendance']))
            : null,
        consentGiven: asBool(json['consent_given']),
        lastLocation: json['last_location'] is Map
            ? LocationPoint.fromJson(asMap(json['last_location']))
            : null,
        lastSync: json['last_sync'] is Map ? SyncSummary.fromJson(asMap(json['last_sync'])) : null,
        todayVisitsCount: asInt(json['today_visits_count']) ?? 0,
        lastVisit: json['last_visit'] is Map
            ? SupervisionVisit.fromJson(asMap(json['last_visit']))
            : null,
      );
}

class SupervisionTeam {
  const SupervisionTeam({this.members = const [], this.serverTime});

  final List<TeamMember> members;
  final DateTime? serverTime;

  factory SupervisionTeam.fromJson(Map<String, dynamic> json) => SupervisionTeam(
        members: asList(json['members']).map((e) => TeamMember.fromJson(asMap(e))).toList(),
        serverTime: asDateTime(json['server_time']),
      );
}

class SupervisionCalls {
  const SupervisionCalls({required this.period, this.rows = const [], this.serverTime});

  final PeriodRange period;
  final List<SalesSummaryRow> rows;
  final DateTime? serverTime;

  factory SupervisionCalls.fromJson(Map<String, dynamic> json) => SupervisionCalls(
        period: PeriodRange.fromJson(asMap(json['period'])),
        rows: asList(json['rows']).map((e) => SalesSummaryRow.fromJson(asMap(e))).toList(),
        serverTime: asDateTime(json['server_time']),
      );
}

class RouteStop {
  const RouteStop({
    required this.customer,
    this.customerName,
    this.sequence,
    this.plannedStatus,
    this.actualStatus,
    this.visit,
  });

  final String customer;
  final String? customerName;
  final int? sequence;
  final String? plannedStatus;
  final String? actualStatus;
  final SupervisionVisit? visit;

  factory RouteStop.fromJson(Map<String, dynamic> json) => RouteStop(
        customer: asString(json['customer']) ?? '',
        customerName: asString(json['customer_name']),
        sequence: asInt(json['sequence']),
        plannedStatus: asString(json['planned_status']),
        actualStatus: asString(json['actual_status']),
        visit: json['visit'] is Map ? SupervisionVisit.fromJson(asMap(json['visit'])) : null,
      );
}

class RouteSummary {
  const RouteSummary({
    this.planned = 0,
    this.visited = 0,
    this.completed = 0,
    this.missed = 0,
    this.additional = 0,
  });

  final int planned;
  final int visited;
  final int completed;
  final int missed;
  final int additional;

  factory RouteSummary.fromJson(Map<String, dynamic> json) => RouteSummary(
        planned: asInt(json['planned']) ?? 0,
        visited: asInt(json['visited']) ?? 0,
        completed: asInt(json['completed']) ?? 0,
        missed: asInt(json['missed']) ?? 0,
        additional: asInt(json['additional']) ?? 0,
      );
}

class RouteGroup {
  const RouteGroup({
    this.routePlan,
    required this.salesPerson,
    this.salesPersonName,
    this.visitDate,
    this.weekOfMonth,
    this.stops = const [],
    this.additionalVisits = const [],
    this.summary = const RouteSummary(),
  });

  final String? routePlan;
  final String salesPerson;
  final String? salesPersonName;
  final DateTime? visitDate;
  final int? weekOfMonth;
  final List<RouteStop> stops;
  final List<SupervisionVisit> additionalVisits;
  final RouteSummary summary;

  factory RouteGroup.fromJson(Map<String, dynamic> json) => RouteGroup(
        routePlan: asString(json['route_plan']),
        salesPerson: asString(json['sales_person']) ?? '',
        salesPersonName: asString(json['sales_person_name']),
        visitDate: asDateTime(json['visit_date']),
        weekOfMonth: asInt(json['week_of_month']),
        stops: asList(json['stops']).map((e) => RouteStop.fromJson(asMap(e))).toList(),
        additionalVisits: asList(json['additional_visits'])
            .map((e) => SupervisionVisit.fromJson(asMap(e)))
            .toList(),
        summary: RouteSummary.fromJson(asMap(json['summary'])),
      );
}

class SupervisionRoutes {
  const SupervisionRoutes({required this.period, this.routes = const [], this.serverTime});

  final PeriodRange period;
  final List<RouteGroup> routes;
  final DateTime? serverTime;

  factory SupervisionRoutes.fromJson(Map<String, dynamic> json) => SupervisionRoutes(
        period: PeriodRange.fromJson(asMap(json['period'])),
        routes: asList(json['routes']).map((e) => RouteGroup.fromJson(asMap(e))).toList(),
        serverTime: asDateTime(json['server_time']),
      );
}

class SupervisionAlert {
  const SupervisionAlert({
    required this.type,
    required this.code,
    this.severity = 'info',
    this.salesPerson,
    this.salesPersonName,
    this.customer,
    this.customerName,
    this.visit,
    this.checkin,
    this.date,
    this.time,
    this.message,
  });

  final String type;
  final String code;
  final String severity;
  final String? salesPerson;
  final String? salesPersonName;
  final String? customer;
  final String? customerName;
  final String? visit;
  final String? checkin;
  final DateTime? date;
  final DateTime? time;
  final String? message;

  factory SupervisionAlert.fromJson(Map<String, dynamic> json) => SupervisionAlert(
        type: asString(json['type']) ?? '',
        code: asString(json['code']) ?? '',
        severity: asString(json['severity']) ?? 'info',
        salesPerson: asString(json['sales_person']),
        salesPersonName: asString(json['sales_person_name']),
        customer: asString(json['customer']),
        customerName: asString(json['customer_name']),
        visit: asString(json['visit']),
        checkin: asString(json['checkin']),
        date: asDateTime(json['date']),
        time: asDateTime(json['time']),
        message: asString(json['message']),
      );
}

class SupervisionAlertResult {
  const SupervisionAlertResult({
    required this.period,
    this.alerts = const [],
    this.counts = const {},
    this.serverTime,
  });

  final PeriodRange period;
  final List<SupervisionAlert> alerts;
  final Map<String, int> counts;
  final DateTime? serverTime;

  factory SupervisionAlertResult.fromJson(Map<String, dynamic> json) {
    final rawCounts = asMap(json['counts']);
    return SupervisionAlertResult(
      period: PeriodRange.fromJson(asMap(json['period'])),
      alerts: asList(json['alerts']).map((e) => SupervisionAlert.fromJson(asMap(e))).toList(),
      counts: {
        for (final entry in rawCounts.entries) entry.key: asInt(entry.value) ?? 0,
      },
      serverTime: asDateTime(json['server_time']),
    );
  }
}

class LocationMemberTrack {
  const LocationMemberTrack({
    required this.salesPerson,
    this.salesPersonName,
    this.employee,
    this.date,
    this.consentGiven = false,
    this.attendance,
    this.points = const [],
    this.pointCount = 0,
    this.lastPoint,
    this.trackingWindow,
  });

  final String salesPerson;
  final String? salesPersonName;
  final String? employee;
  final DateTime? date;
  final bool consentGiven;
  final AttendanceBrief? attendance;
  final List<LocationPoint> points;
  final int pointCount;
  final LocationPoint? lastPoint;
  final String? trackingWindow;

  String get displayName => salesPersonName ?? salesPerson;

  factory LocationMemberTrack.fromJson(Map<String, dynamic> json) => LocationMemberTrack(
        salesPerson: asString(json['sales_person']) ?? '',
        salesPersonName: asString(json['sales_person_name']),
        employee: asString(json['employee']),
        date: asDateTime(json['date']),
        consentGiven: asBool(json['consent_given']),
        attendance: json['attendance'] is Map
            ? AttendanceBrief.fromJson(asMap(json['attendance']))
            : null,
        points: asList(json['points']).map((e) => LocationPoint.fromJson(asMap(e))).toList(),
        pointCount: asInt(json['point_count']) ?? 0,
        lastPoint: json['last_point'] is Map
            ? LocationPoint.fromJson(asMap(json['last_point']))
            : null,
        trackingWindow: asString(json['tracking_window']),
      );
}

class SupervisionLocation {
  const SupervisionLocation({
    required this.date,
    this.retentionDays = 30,
    this.retentionCutoff,
    this.members = const [],
    this.serverTime,
  });

  final DateTime? date;
  final int retentionDays;
  final DateTime? retentionCutoff;
  final List<LocationMemberTrack> members;
  final DateTime? serverTime;

  factory SupervisionLocation.fromJson(Map<String, dynamic> json) => SupervisionLocation(
        date: asDateTime(json['date']),
        retentionDays: asInt(json['retention_days']) ?? 30,
        retentionCutoff: asDateTime(json['retention_cutoff']),
        members: asList(json['members'])
            .map((e) => LocationMemberTrack.fromJson(asMap(e)))
            .toList(),
        serverTime: asDateTime(json['server_time']),
      );
}

class DashboardTrendPoint {
  const DashboardTrendPoint({this.date, this.amount = 0});

  final DateTime? date;
  final double amount;

  factory DashboardTrendPoint.fromJson(Map<String, dynamic> json) => DashboardTrendPoint(
        date: asDateTime(json['date']),
        amount: asDouble(json['amount']) ?? 0,
      );
}

class RecentOrder {
  const RecentOrder({
    required this.name,
    this.customer,
    this.customerName,
    this.status,
    this.workflowState,
    this.docstatus = 0,
    this.transactionDate,
    this.grandTotal = 0,
    this.currency,
    this.uuid,
  });

  final String name;
  final String? customer;
  final String? customerName;
  final String? status;
  final String? workflowState;
  final int docstatus;
  final DateTime? transactionDate;
  final double grandTotal;
  final String? currency;
  final String? uuid;

  factory RecentOrder.fromJson(Map<String, dynamic> json) => RecentOrder(
        name: asString(json['name']) ?? '',
        customer: asString(json['customer']),
        customerName: asString(json['customer_name']),
        status: asString(json['status']),
        workflowState: asString(json['workflow_state']),
        docstatus: asInt(json['docstatus']) ?? 0,
        transactionDate: asDateTime(json['transaction_date']),
        grandTotal: asDouble(json['grand_total']) ?? 0,
        currency: asString(json['currency']),
        uuid: asString(json['custom_sfa_uuid']),
      );
}

class DashboardData {
  const DashboardData({
    required this.period,
    this.salesPerson,
    this.summary,
    this.trend = const [],
    this.recentVisits = const [],
    this.recentOrders = const [],
    this.attendance,
    this.calls = const CallMetrics(),
    this.outstandingAmount = 0,
    this.totals,
    this.teamSummary = const [],
    this.serverTime,
  });

  final PeriodRange period;
  final SalesSummaryRow? salesPerson;
  final SalesSummaryRow? summary;
  final List<DashboardTrendPoint> trend;
  final List<SupervisionVisit> recentVisits;
  final List<RecentOrder> recentOrders;
  final AttendanceBrief? attendance;
  final CallMetrics calls;
  final double outstandingAmount;
  final SummaryTotals? totals;
  final List<SalesSummaryRow> teamSummary;
  final DateTime? serverTime;

  factory DashboardData.fromJson(Map<String, dynamic> json) {
    final outstanding = asMap(json['outstanding']);
    return DashboardData(
      period: PeriodRange.fromJson(asMap(json['period'])),
      salesPerson: json['sales_person'] is Map
          ? SalesSummaryRow.fromJson(asMap(json['sales_person']))
          : null,
      summary: json['summary'] is Map ? SalesSummaryRow.fromJson(asMap(json['summary'])) : null,
      trend: asList(json['trend']).map((e) => DashboardTrendPoint.fromJson(asMap(e))).toList(),
      recentVisits:
          asList(json['recent_visits']).map((e) => SupervisionVisit.fromJson(asMap(e))).toList(),
      recentOrders: asList(json['recent_orders']).map((e) => RecentOrder.fromJson(asMap(e))).toList(),
      attendance: json['attendance'] is Map
          ? AttendanceBrief.fromJson(asMap(json['attendance']))
          : null,
      calls: CallMetrics.fromJson(asMap(json['calls'])),
      outstandingAmount: asDouble(outstanding['amount']) ?? 0,
      totals: json['totals'] is Map ? SummaryTotals.fromJson(asMap(json['totals'])) : null,
      teamSummary:
          asList(json['team_summary']).map((e) => SalesSummaryRow.fromJson(asMap(e))).toList(),
      serverTime: asDateTime(json['server_time']),
    );
  }
}
