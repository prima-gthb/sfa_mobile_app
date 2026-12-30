import '../utils/json_utils.dart';
import 'visit.dart';

class RoutePlanHeader {
  const RoutePlanHeader({
    required this.name,
    this.company,
    this.salesPerson,
    this.weekStartDate,
    this.weekEndDate,
    this.weekOfMonth,
    this.status,
    this.totalOutlets,
    this.totalDistanceKm,
  });

  final String name;
  final String? company;
  final String? salesPerson;
  final DateTime? weekStartDate;
  final DateTime? weekEndDate;
  final int? weekOfMonth;
  final String? status;
  final int? totalOutlets;
  final double? totalDistanceKm;

  factory RoutePlanHeader.fromJson(Map<String, dynamic> json) => RoutePlanHeader(
        name: asString(json['name']) ?? '',
        company: asString(json['company']),
        salesPerson: asString(json['sales_person']),
        weekStartDate: asDateTime(json['week_start_date']),
        weekEndDate: asDateTime(json['week_end_date']),
        weekOfMonth: asInt(json['week_of_month']),
        status: asString(json['status']),
        totalOutlets: asInt(json['total_outlets']),
        totalDistanceKm: asDouble(json['total_distance_km']),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'company': company,
        'sales_person': salesPerson,
        'week_start_date': weekStartDate?.toIso8601String(),
        'week_end_date': weekEndDate?.toIso8601String(),
        'week_of_month': weekOfMonth,
        'status': status,
        'total_outlets': totalOutlets,
        'total_distance_km': totalDistanceKm,
      };
}

class RouteStop {
  const RouteStop({
    required this.name,
    required this.customer,
    required this.customerName,
    this.sequence = 0,
    this.dayOfWeek,
    this.visitDate,
    this.latitude,
    this.longitude,
    this.status,
    this.distanceFromPrevKm,
    this.visit,
  });

  final String name;
  final String customer;
  final String customerName;
  final int sequence;
  final String? dayOfWeek;
  final DateTime? visitDate;
  final double? latitude;
  final double? longitude;
  final String? status;
  final double? distanceFromPrevKm;
  final Visit? visit;

  factory RouteStop.fromJson(Map<String, dynamic> json) {
    final visitRaw = json['visit'];
    return RouteStop(
      name: asString(json['name']) ?? '',
      customer: asString(json['customer']) ?? '',
      customerName: asString(json['customer_name']) ?? asString(json['customer']) ?? '',
      sequence: asInt(json['sequence']) ?? 0,
      dayOfWeek: asString(json['day_of_week']),
      visitDate: asDateTime(json['visit_date']),
      latitude: asDouble(json['latitude']),
      longitude: asDouble(json['longitude']),
      status: asString(json['status']),
      distanceFromPrevKm: asDouble(json['distance_from_prev_km']),
      visit: visitRaw is Map ? Visit.fromJson(asMap(visitRaw)) : null,
    );
  }

  bool get hasActiveVisit => visit != null && visit!.isCheckedIn;
  bool get hasCompletedVisit => visit != null && visit!.isCompleted;

  Map<String, dynamic> toJson() => {
        'name': name,
        'customer': customer,
        'customer_name': customerName,
        'sequence': sequence,
        'day_of_week': dayOfWeek,
        'visit_date': visitDate?.toIso8601String(),
        'latitude': latitude,
        'longitude': longitude,
        'status': status,
        'distance_from_prev_km': distanceFromPrevKm,
        'visit': visit?.toJson(),
      };
}

class TodayRoute {
  const TodayRoute({
    this.routePlan,
    this.stops = const [],
    this.date,
    this.serverTime,
    required this.fetchedAt,
  });

  final RoutePlanHeader? routePlan;
  final List<RouteStop> stops;
  final DateTime? date;
  final DateTime? serverTime;
  final DateTime fetchedAt;

  bool get hasPlan => routePlan != null;

  factory TodayRoute.fromJson(
    Map<String, dynamic> json, {
    DateTime? fetchedAt,
  }) {
    final planRaw = json['route_plan'];
    return TodayRoute(
      routePlan: planRaw is Map ? RoutePlanHeader.fromJson(asMap(planRaw)) : null,
      stops: asList(json['stops']).map((e) => RouteStop.fromJson(asMap(e))).toList(),
      date: asDateTime(json['date']),
      serverTime: asDateTime(json['server_time']),
      fetchedAt: fetchedAt ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() => {
        'route_plan': routePlan?.toJson(),
        'stops': stops.map((e) => e.toJson()).toList(),
        'date': date?.toIso8601String(),
        'server_time': serverTime?.toIso8601String(),
      };
}
