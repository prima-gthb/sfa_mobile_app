import '../utils/json_utils.dart';
import 'outlet.dart';
import 'sales_order.dart';
import 'stock.dart';

class SyncPullData {
  const SyncPullData({
    this.serverTime,
    this.stockSyncedAt,
    this.customers = const [],
    this.items = const [],
    this.warehouses = const [],
    this.stockSnapshot = const [],
    this.pricingRules = const [],
    this.salesOrders = const [],
    this.salesPerson,
    this.employeeName,
    this.inactiveItemCodes = const [],
    this.hasMoreCustomers = false,
    this.hasMoreItems = false,
    this.nextCustomerCursor,
    this.nextItemCursor,
    this.inactiveCustomers = const [],
    this.queueDecisions = const [],
  });

  final DateTime? serverTime;
  final DateTime? stockSyncedAt;
  final List<Outlet> customers;
  final List<CatalogItem> items;
  final List<WarehouseInfo> warehouses;
  final List<StockSnapshotRow> stockSnapshot;
  final List<PromoRuleInfo> pricingRules;
  final List<SalesOrder> salesOrders;
  final String? salesPerson;
  final String? employeeName;
  final List<String> inactiveItemCodes;
  final bool hasMoreCustomers;
  final bool hasMoreItems;
  final String? nextCustomerCursor;
  final String? nextItemCursor;
  final List<String> inactiveCustomers;
  final List<QueueDecision> queueDecisions;

  bool get hasMore => hasMoreCustomers || hasMoreItems;

  DateTime? get syncedAt => stockSyncedAt ?? serverTime;

  factory SyncPullData.fromJson(Map<String, dynamic> json) {
    final employeeRaw = json['employee'];
    String? employeeName;
    if (employeeRaw is Map) {
      employeeName = asString(asMap(employeeRaw)['employee_name']) ??
          asString(asMap(employeeRaw)['name']);
    }
    return SyncPullData(
      serverTime: asDateTime(json['server_time']),
      stockSyncedAt: asDateTime(json['stock_synced_at']) ?? asDateTime(json['server_time']),
      customers: asList(json['customers'])
          .map((e) => Outlet.fromJson(asMap(e)))
          .toList(),
      items: asList(json['items']).map((e) => CatalogItem.fromJson(asMap(e))).toList(),
      warehouses: asList(json['warehouses'])
          .map((e) => WarehouseInfo.fromJson(asMap(e)))
          .toList(),
      stockSnapshot: asList(json['stock_snapshot'])
          .map((e) => StockSnapshotRow.fromJson(asMap(e)))
          .toList(),
      pricingRules: asList(json['pricing_rules'])
          .map((e) => PromoRuleInfo.fromJson(asMap(e)))
          .toList(),
      salesOrders: asList(json['sales_orders'])
          .map((e) => SalesOrder.fromJson(asMap(e)))
          .toList(),
      salesPerson: asString(json['sales_person']),
      employeeName: employeeName,
      inactiveItemCodes: asList(json['inactive_item_codes'])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      hasMoreCustomers: asBool(json['customers_has_more']),
      hasMoreItems: asBool(json['items_has_more']),
      nextCustomerCursor: asString(json['next_customer_cursor']),
      nextItemCursor: asString(json['next_item_cursor']),
      inactiveCustomers: asList(json['inactive_customers'])
          .map((e) => e.toString().trim())
          .where((e) => e.isNotEmpty)
          .toList(),
      queueDecisions: asList(json['queue_decisions'])
          .map((e) => QueueDecision.fromJson(asMap(e)))
          .toList(),
    );
  }
}

class SyncOperationResult {
  const SyncOperationResult({
    required this.opUuid,
    required this.type,
    required this.status,
    this.data,
    this.message,
    this.errorCode,
  });

  final String opUuid;
  final String type;
  final String status;
  final Map<String, dynamic>? data;
  final String? message;
  final String? errorCode;

  bool get isSuccess => status == 'success' || status == 'exists';
  bool get isConflict => status == 'conflict';
  bool get isFailed => status == 'failed';

  OrderResult? get orderResult {
    final payload = data;
    if (payload != null && payload['order'] is Map) {
      return OrderResult.fromJson(payload);
    }
    return null;
  }

  factory SyncOperationResult.fromJson(Map<String, dynamic> json) {
    final dataRaw = json['data'];
    return SyncOperationResult(
      opUuid: asString(json['op_uuid']) ?? '',
      type: asString(json['type']) ?? '',
      status: asString(json['status']) ?? 'failed',
      data: dataRaw is Map ? Map<String, dynamic>.from(dataRaw) : null,
      message: asString(json['message']),
      errorCode: asString(json['error_code']),
    );
  }
}

class SyncPushResult {
  const SyncPushResult({
    this.results = const [],
    this.total = 0,
    this.success = 0,
    this.exists = 0,
    this.conflict = 0,
    this.failed = 0,
    this.serverTime,
  });

  final List<SyncOperationResult> results;
  final int total;
  final int success;
  final int exists;
  final int conflict;
  final int failed;
  final DateTime? serverTime;

  int get succeeded => success + exists;

  factory SyncPushResult.fromJson(Map<String, dynamic> json) {
    final summary = asMap(json['summary']);
    return SyncPushResult(
      results: asList(json['results'])
          .map((e) => SyncOperationResult.fromJson(asMap(e)))
          .toList(),
      total: asInt(summary['total']) ?? 0,
      success: asInt(summary['success']) ?? 0,
      exists: asInt(summary['exists']) ?? 0,
      conflict: asInt(summary['conflict']) ?? 0,
      failed: asInt(summary['failed']) ?? 0,
      serverTime: asDateTime(json['server_time']),
    );
  }
}

class QueueDecision {
  const QueueDecision({
    required this.actionUuid,
    required this.transactionType,
    required this.transactionUuid,
    required this.decision,
    this.reference,
    this.reason,
    this.rejectionReason,
    this.decidedBy,
    this.decidedAt,
  });

  final String actionUuid;
  final String transactionType;
  final String transactionUuid;
  final String decision;
  final String? reference;
  final String? reason;
  final String? rejectionReason;
  final String? decidedBy;
  final DateTime? decidedAt;

  bool get isFinalDecision {
    final normalized = decision.trim().toLowerCase();
    return normalized == 'ditolak' || normalized == 'sudah dicatat';
  }

  factory QueueDecision.fromJson(Map<String, dynamic> json) => QueueDecision(
    actionUuid: asString(json['action_uuid']) ?? '',
    transactionType: asString(json['transaction_type']) ?? '',
    transactionUuid: asString(json['transaction_uuid']) ?? '',
    decision: asString(json['decision']) ?? '',
    reference: asString(json['decision_reference']),
    reason: asString(json['decision_reason']),
    rejectionReason: asString(json['reason']),
    decidedBy: asString(json['decided_by']),
    decidedAt: asDateTime(json['decided_at']),
  );
}
