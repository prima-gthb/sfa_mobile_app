import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/credit.dart';
import '../../core/models/sales_order.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';
import '../sync/sync_repository.dart';

class OrdersResult {
  const OrdersResult({
    required this.orders,
    this.syncedAt,
    this.fromCache = false,
  });

  final List<SalesOrder> orders;
  final DateTime? syncedAt;
  final bool fromCache;
}

class OrderDetailOutcome {
  const OrderDetailOutcome({
    required this.result,
    this.fromCache = false,
    this.syncedAt,
  });

  final OrderResult result;
  final bool fromCache;
  final DateTime? syncedAt;
}

class OrderSaveOutcome {
  const OrderSaveOutcome({
    required this.status,
    this.orderResult,
    this.message,
  });

  final String status;
  final OrderResult? orderResult;
  final String? message;

  bool get isSynced => status == 'success' || status == 'exists';
  bool get isConflict => status == 'conflict';
  bool get isFailed => status == 'failed';
}

class OrderRepository {
  OrderRepository(this._api, this._db, this._syncRepository, this._owner);

  final SfaApi _api;
  final AppDatabase _db;
  final SyncRepository _syncRepository;
  final OwnerScope? _owner;

  Future<OrderSaveOutcome> saveDraft(
    Map<String, dynamic> payload, {
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
  }) async {
    final uuid = (payload['uuid'] ?? '').toString();
    if (uuid.isEmpty) {
      throw ArgumentError('uuid wajib diisi untuk draft order.');
    }
    await _syncRepository.enqueue(
      opType: 'sales_order',
      payload: payload,
      opUuid: uuid,
    );
    return _pushOutcome(
      uuid,
      maxRetries: maxRetries,
      deviceId: deviceId,
      appVersion: appVersion,
    );
  }

  Future<OrderSaveOutcome> updateDraft(
    Map<String, dynamic> payload, {
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
  }) async {
    try {
      final result = await _api.updateOrderDraft(payload);
      final order = result.result?.order;
      final owner = _owner;
      if (order != null && order.name.isNotEmpty && owner != null) {
        await _db.cacheOrders([order], owner: owner);
      }
      return OrderSaveOutcome(
        status: result.status,
        orderResult: result.result,
        message: result.message,
      );
    } on ApiException catch (e) {
      if (!e.isNetwork) rethrow;
      final opUuid = const Uuid().v4();
      await _syncRepository.enqueue(
        opType: 'sales_order_update',
        payload: payload,
        opUuid: opUuid,
      );
      return _pushOutcome(
        opUuid,
        maxRetries: maxRetries,
        deviceId: deviceId,
        appVersion: appVersion,
      );
    }
  }

  Future<OrderSaveOutcome> _pushOutcome(
    String opUuid, {
    required int maxRetries,
    String? deviceId,
    String? appVersion,
  }) async {
    final report = await _syncRepository.pushOutbox(
      maxRetries: maxRetries,
      deviceId: deviceId,
      appVersion: appVersion,
    );
    final result = report.result?.results
        .where((row) => row.opUuid == opUuid)
        .firstOrNull;
    if (result != null) {
      if (result.isSuccess || result.isConflict) {
        return OrderSaveOutcome(
          status: result.status,
          orderResult: result.orderResult,
          message: result.message,
        );
      }
      return OrderSaveOutcome(
        status: result.isFailed ? 'failed' : 'pending',
        message: result.message,
      );
    }
    if (report.networkError != null) {
      return OrderSaveOutcome(status: 'pending', message: report.networkError);
    }
    final owner = _owner;
    final entries = owner == null
        ? const <SyncOutboxEntry>[]
        : await _db.getOutboxEntries(owner: owner);
    final entry = entries.where((e) => e.opUuid == opUuid).firstOrNull;
    if (entry == null) {
      return const OrderSaveOutcome(
        status: 'pending',
        message: 'Draft tersimpan di antrean sinkronisasi.',
      );
    }
    if (entry.status == 'synced') {
      final cached = entry.serverName == null || owner == null
          ? null
          : await _db.getCachedOrder(entry.serverName!, owner: owner);
      return OrderSaveOutcome(
        status: 'success',
        orderResult: cached == null ? null : OrderResult(order: cached),
      );
    }
    if (entry.status == 'conflict') {
      OrderResult? conflictResult;
      if (entry.conflictJson != null && entry.conflictJson!.isNotEmpty) {
        try {
          conflictResult = OrderResult.fromJson(
            Map<String, dynamic>.from(jsonDecode(entry.conflictJson!) as Map),
          );
        } catch (_) {}
      }
      return OrderSaveOutcome(
        status: 'conflict',
        orderResult: conflictResult,
        message: entry.lastError ?? 'Terjadi konflik data dengan server.',
      );
    }
    return OrderSaveOutcome(
      status: entry.status == 'failed' ? 'failed' : 'pending',
      message: entry.lastError ?? 'Draft tersimpan di antrean sinkronisasi.',
    );
  }

  Future<OrdersResult> listOrders({String? status, String? customer}) async {
    final owner = _owner;
    try {
      final orders = await _api.listOrders(status: status, customer: customer);
      if (owner != null) {
        await _db.cacheOrders(orders, owner: owner);
      }
      return OrdersResult(orders: orders, syncedAt: DateTime.now());
    } on ApiException {
      if (owner == null) rethrow;
      var cached = await _db.getCachedOrders(owner: owner);
      if (status != null && status.isNotEmpty) {
        cached = cached.where((o) => o.status == status).toList();
      }
      if (customer != null && customer.isNotEmpty) {
        cached = cached.where((o) => o.customer == customer).toList();
      }
      if (cached.isNotEmpty) {
        return OrdersResult(
          orders: cached,
          syncedAt: await _db.ordersSyncedAt(owner: owner),
          fromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<OrderDetailOutcome> detail(String name) async {
    final owner = _owner;
    try {
      final result = await _api.orderDetail(name);
      if (result.order.name.isNotEmpty && owner != null) {
        await _db.cacheOrders([result.order], owner: owner);
      }
      return OrderDetailOutcome(result: result);
    } on ApiException {
      if (owner == null) rethrow;
      final cached = await _db.getCachedOrder(name, owner: owner);
      if (cached != null) {
        return OrderDetailOutcome(
          result: OrderResult(order: cached),
          fromCache: true,
          syncedAt: await _db.ordersSyncedAt(owner: owner),
        );
      }
      rethrow;
    }
  }

  Future<CreditStatus> creditStatus(String customer) =>
      _api.creditStatus(customer);

  Future<OrderMutationResult> workflowAction({
    required String name,
    required String action,
  }) async {
    final result = await _api.orderWorkflowAction(name: name, action: action);
    final order = result.result?.order;
    final owner = _owner;
    if (order != null && order.name.isNotEmpty && owner != null) {
      await _db.cacheOrders([order], owner: owner);
    }
    return result;
  }

  Future<OrderPdfInfo> orderPdf(String name) => _api.orderPrintPdf(name);

  /// Order lokal dari antrean sinkron (belum punya nomor server) untuk cetak estimasi.
  Future<SalesOrder?> localOrder(String opUuid) async {
    final owner = _owner;
    if (owner == null) return null;
    final entries = await _db.getOutboxEntries(owner: owner);
    final entry = entries
        .where((e) => e.opUuid == opUuid && e.opType == 'sales_order')
        .firstOrNull;
    if (entry == null) return null;
    Map<String, dynamic> payload;
    try {
      payload = Map<String, dynamic>.from(jsonDecode(entry.payloadJson) as Map);
    } catch (_) {
      payload = const {};
    }
    final catalog = await _db.getCachedCatalogItems(owner: owner);
    final names = {for (final item in catalog) item.itemCode: item.itemName};
    final rawItems = payload['items'];
    final items = <SalesOrderItem>[];
    if (rawItems is List) {
      for (final raw in rawItems) {
        if (raw is! Map) continue;
        final code = raw['item_code']?.toString() ?? '';
        if (code.isEmpty) continue;
        items.add(
          SalesOrderItem(
            itemCode: code,
            itemName: names[code] ?? code,
            qty: double.tryParse(raw['qty'].toString()) ?? 0,
            uom: raw['uom']?.toString(),
            rate: 0,
            amount: 0,
          ),
        );
      }
    }
    String? customerName;
    final customer = payload['customer']?.toString() ?? '';
    if (customer.isNotEmpty) {
      final outlets = await _db.getCachedOutlets(owner: owner);
      for (final outlet in outlets) {
        if (outlet.name == customer) {
          customerName = outlet.customerName;
          break;
        }
      }
    }
    return SalesOrder(
      name: entry.opUuid,
      customer: customer,
      customerName: customerName,
      status: 'Estimasi',
      workflowState: 'Offline',
      docstatus: 0,
      customSfaUuid: entry.opUuid,
      customSfaStoreVisit: payload['store_visit']?.toString(),
      transactionDate: entry.createdAt,
      items: items,
    );
  }
}

final orderRepositoryProvider = Provider<OrderRepository>(
  (ref) => OrderRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(syncRepositoryProvider),
    ref.watch(currentOwnerProvider),
  ),
);
