import '../utils/json_utils.dart';

class Visit {
  const Visit({
    required this.name,
    this.uuid,
    this.customer,
    this.customerName,
    this.salesPerson,
    this.employee,
    this.status,
    this.geoStatus,
    this.checkinTime,
    this.checkoutTime,
    this.durationMinutes,
    this.checkinLatitude,
    this.checkinLongitude,
    this.checkinAccuracy,
    this.checkinDistanceM,
    this.checkinPhoto,
    this.checkoutLatitude,
    this.checkoutLongitude,
    this.checkoutPhoto,
    this.hasOrder = false,
    this.noOrderReason,
    this.noOrderNotes,
    this.salesOrder,
    this.salesInvoice,
    this.routePlan,
    this.routePlanStop,
    this.notes,
    this.forceClosed = false,
    this.forceCloseReason,
    this.forceClosedBy,
    this.forceClosedAt,
  });

  final String name;
  final String? uuid;
  final String? customer;
  final String? customerName;
  final String? salesPerson;
  final String? employee;
  final String? status;
  final String? geoStatus;
  final DateTime? checkinTime;
  final DateTime? checkoutTime;
  final int? durationMinutes;
  final double? checkinLatitude;
  final double? checkinLongitude;
  final double? checkinAccuracy;
  final double? checkinDistanceM;
  final String? checkinPhoto;
  final double? checkoutLatitude;
  final double? checkoutLongitude;
  final String? checkoutPhoto;
  final bool hasOrder;
  final String? noOrderReason;
  final String? noOrderNotes;
  final String? salesOrder;
  final String? salesInvoice;
  final String? routePlan;
  final String? routePlanStop;
  final String? notes;
  final bool forceClosed;
  final String? forceCloseReason;
  final String? forceClosedBy;
  final DateTime? forceClosedAt;

  bool get isCheckedIn => status == 'Checked In';
  bool get isCompleted => status == 'Completed';

  /// Kunjungan lokal belum punya nama server; `name` sama dengan UUID.
  bool get isLocal => uuid != null && uuid!.isNotEmpty && name == uuid;

  factory Visit.fromJson(Map<String, dynamic> json) => Visit(
        name: asString(json['name']) ?? '',
        uuid: asString(json['uuid']),
        customer: asString(json['customer']),
        customerName: asString(json['customer_name']),
        salesPerson: asString(json['sales_person']),
        employee: asString(json['employee']),
        status: asString(json['status']),
        geoStatus: asString(json['geo_status']),
        checkinTime: asDateTime(json['checkin_time']),
        checkoutTime: asDateTime(json['checkout_time']),
        durationMinutes: asInt(json['duration_minutes']),
        checkinLatitude: asDouble(json['checkin_latitude']),
        checkinLongitude: asDouble(json['checkin_longitude']),
        checkinAccuracy: asDouble(json['checkin_accuracy']),
        checkinDistanceM: asDouble(json['checkin_distance_m']),
        checkinPhoto: asString(json['checkin_photo']),
        checkoutLatitude: asDouble(json['checkout_latitude']),
        checkoutLongitude: asDouble(json['checkout_longitude']),
        checkoutPhoto: asString(json['checkout_photo']),
        hasOrder: asBool(json['has_order']),
        noOrderReason: asString(json['no_order_reason']),
        noOrderNotes: asString(json['no_order_notes']),
        salesOrder: asString(json['sales_order']),
        salesInvoice: asString(json['sales_invoice']),
        routePlan: asString(json['route_plan']),
        routePlanStop: asString(json['route_plan_stop']),
        notes: asString(json['notes']),
        forceClosed: asBool(json['force_closed']),
        forceCloseReason: asString(json['force_close_reason']),
        forceClosedBy: asString(json['force_closed_by']),
        forceClosedAt: asDateTime(json['force_closed_at']),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'uuid': uuid,
        'customer': customer,
        'customer_name': customerName,
        'sales_person': salesPerson,
        'employee': employee,
        'status': status,
        'geo_status': geoStatus,
        'checkin_time': checkinTime?.toIso8601String(),
        'checkout_time': checkoutTime?.toIso8601String(),
        'duration_minutes': durationMinutes,
        'checkin_latitude': checkinLatitude,
        'checkin_longitude': checkinLongitude,
        'checkin_accuracy': checkinAccuracy,
        'checkin_distance_m': checkinDistanceM,
        'checkin_photo': checkinPhoto,
        'checkout_latitude': checkoutLatitude,
        'checkout_longitude': checkoutLongitude,
        'checkout_photo': checkoutPhoto,
        'has_order': hasOrder ? 1 : 0,
        'no_order_reason': noOrderReason,
        'no_order_notes': noOrderNotes,
        'sales_order': salesOrder,
        'sales_invoice': salesInvoice,
        'route_plan': routePlan,
        'route_plan_stop': routePlanStop,
        'notes': notes,
        'force_closed': forceClosed ? 1 : 0,
        'force_close_reason': forceCloseReason,
        'force_closed_by': forceClosedBy,
        'force_closed_at': forceClosedAt?.toIso8601String(),
      };
}
