import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/credit.dart';
import 'package:sfa_mobile/core/models/outlet.dart';
import 'package:sfa_mobile/core/models/sales_order.dart';
import 'package:sfa_mobile/core/models/stock.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/features/orders/order_repository.dart';
import 'package:sfa_mobile/features/stock/stock_repository.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';
import 'support/test_owner.dart';

class _FakeSfaApi extends SfaApi {
  _FakeSfaApi()
      : super(
          ApiClient(
            serverUrl: 'https://example.test',
            tokenReader: () async => null,
          ),
        );

  SyncPullData? pullResult;
  ApiException? pullError;
  SyncPullData Function(String? customerCursor, String? itemCursor)?
  pullPageHandler;
  final List<(String?, String?)> pullCalls = [];
  final List<bool?> pullIncludeExtras = [];
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  ApiException? pushError;
  List<Map<String, dynamic>>? lastPushOperations;
  final List<Map<String, dynamic>> logs = [];
  List<SalesOrder>? ordersResult;
  ApiException? ordersError;
  OrderResult? detailResult;
  ApiException? detailError;
  OrderMutationResult? updateDraftResult;
  ApiException? updateDraftError;
  ApiException? stockSearchError;
  StockSearchResult? stockSearchResult;

  @override
  Future<SyncPullData> syncPull({
    String? customerCursor,
    String? itemCursor,
    bool? includeExtras,
  }) async {
    pullCalls.add((customerCursor, itemCursor));
    pullIncludeExtras.add(includeExtras);
    if (pullError != null) throw pullError!;
    final handler = pullPageHandler;
    if (handler != null) return handler(customerCursor, itemCursor);
    return pullResult ?? const SyncPullData();
  }

  @override
  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    lastPushOperations = operations;
    if (pushError != null) throw pushError!;
    return pushHandler?.call(operations) ??
        const SyncPushResult(total: 0, success: 0, results: []);
  }

  @override
  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async {
    logs.add(payload);
    return {'status': 'success', 'data': {}};
  }

  @override
  Future<List<SalesOrder>> listOrders({
    String? status,
    String? customer,
    int limit = 50,
  }) async {
    if (ordersError != null) throw ordersError!;
    return ordersResult ?? const [];
  }

  @override
  Future<OrderResult> orderDetail(String name) async {
    if (detailError != null) throw detailError!;
    return detailResult!;
  }

  @override
  Future<OrderMutationResult> updateOrderDraft(Map<String, dynamic> payload) async {
    if (updateDraftError != null) throw updateDraftError!;
    return updateDraftResult!;
  }

  @override
  Future<CreditStatus> creditStatus(String customer) async => CreditStatus(
        customer: customer,
        creditLimit: 50000,
        outstanding: 10000,
        remaining: 40000,
      );

  @override
  Future<StockSearchResult> searchStock({
    String? search,
    String? barcode,
    String? customer,
    String? warehouse,
    double qty = 1,
    String? uom,
    int limit = 30,
    bool activeOnly = true,
  }) async {
    if (stockSearchError != null) throw stockSearchError!;
    return stockSearchResult!;
  }
}

SyncOperationResult _okResult(String opUuid, String orderName, {double total = 18000}) {
  return SyncOperationResult(
    opUuid: opUuid,
    type: 'sales_order',
    status: 'success',
    data: {
      'order': {
        'name': orderName,
        'customer': 'CUST-1',
        'customer_name': 'Toko Makmur',
        'docstatus': 0,
        'status': 'Draft',
        'workflow_state': 'Draf',
        'currency': 'IDR',
        'grand_total': total,
        'custom_sfa_uuid': opUuid,
        'items': [
          {
            'item_code': 'A1',
            'item_name': 'Kopi Bubuk',
            'qty': 2,
            'uom': 'Nos',
            'rate': 9000,
            'amount': total,
          },
        ],
      },
      'warnings': [
        {
          'type': 'stock',
          'code': 'insufficient_stock',
          'message': 'Stok A1 kurang.',
          'item_code': 'A1',
          'warehouse': 'WH-A',
        },
      ],
    },
  );
}

Map<String, dynamic> _payload(String uuid) => {
      'uuid': uuid,
      'customer': 'CUST-1',
      'client_created_at': '2026-02-01T08:00:00Z',
      'items': [
        {'item_code': 'A1', 'qty': 2, 'uom': 'Nos'},
      ],
    };

void main() {
  test('saveDraft online: outbox synced, order tercache, log terkirim, anti-duplikat', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final orderRepo = OrderRepository(api, db, syncRepo, testOwner);
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          success: ops.length,
          results: [for (final op in ops) _okResult(op['op_uuid'] as String, 'SAL-ORD-0001')],
        );

    final outcome = await orderRepo.saveDraft(_payload('uid-1'));
    expect(outcome.isSynced, isTrue);
    expect(outcome.orderResult?.order.name, 'SAL-ORD-0001');
    expect(outcome.orderResult?.order.grandTotal, 18000);
    expect(outcome.orderResult?.warnings.single.isStock, isTrue);

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'synced');
    expect(entries.single.serverName, 'SAL-ORD-0001');
    expect(await db.outboxCount(statuses: const ['pending'], owner: testOwner, ), 0);
    expect(await db.getCachedOrder('SAL-ORD-0001', owner: testOwner, ), isNotNull);
    expect(api.logs.single['status'], 'Success');
    expect(api.logs.single['total_records'], 1);
    expect(api.logs.single['success_records'], 1);

    // Enqueue ulang dengan uuid sama tidak menambah baris outbox.
    final again = await syncRepo.enqueue(
      opType: 'sales_order',
      payload: _payload('uid-1'),
      opUuid: 'uid-1',
    );
    expect(again, isFalse);
    expect((await db.getOutboxEntries(owner: testOwner)).length, 1);

    // Push ulang tidak mengirim operasi yang sudah synced.
    final secondReport = await syncRepo.pushOutbox();
    expect(secondReport.entriesProcessed, 0);
    expect(api.lastPushOperations, hasLength(1));
  });

  test('konflik push ditandai dan bisa diselesaikan dengan data server', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final orderRepo = OrderRepository(api, db, syncRepo, testOwner);
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          conflict: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: 'sales_order',
                status: 'conflict',
                message: 'Payload berbeda',
                data: {
                  'order': {
                    'name': 'SAL-ORD-0009',
                    'customer': 'CUST-1',
                    'grand_total': 27000,
                    'docstatus': 0,
                    'status': 'Draft',
                  },
                  'conflict': true,
                  'reason': 'Payload berbeda',
                },
              ),
          ],
        );

    final outcome = await orderRepo.saveDraft(_payload('uid-2'));
    expect(outcome.isConflict, isTrue);
    expect(outcome.orderResult?.order.name, 'SAL-ORD-0009');
    expect(outcome.orderResult?.conflict, isTrue);

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'conflict');
    expect(entries.single.serverName, 'SAL-ORD-0009');
    expect(entries.single.conflictJson, contains('SAL-ORD-0009'));

    await syncRepo.resolveConflictWithServer('uid-2');
    final resolvedEntries = await db.getOutboxEntries(owner: testOwner);
    final resolved = resolvedEntries.firstWhere((e) => e.opUuid == 'uid-2');
    expect(resolved.status, 'synced');
    expect(resolved.conflictJson, isNull);
    final useServerLog = resolvedEntries
        .firstWhere(
          (e) =>
              e.opType == 'queue_action' &&
              (jsonDecode(e.payloadJson) as Map)['action'] == 'use_server',
        );
    final useServerPayload =
        jsonDecode(useServerLog.payloadJson) as Map<String, dynamic>;
    expect(useServerPayload['action'], 'use_server');
    expect(useServerPayload['op_type'], 'sales_order');
    expect(useServerPayload['op_uuid'], 'uid-2');
    expect(useServerPayload['reason'], 'Gunakan data server');
    expect((useServerPayload['local_value'] as Map)['customer'], 'CUST-1');
    expect(useServerPayload['server_reference'], 'SAL-ORD-0009');
    expect(
      (useServerPayload['server_value'] as Map)['order']['name'],
      'SAL-ORD-0009',
    );

    await syncRepo.enqueue(
      opType: 'sales_order',
      payload: _payload('uid-3'),
      opUuid: 'uid-3',
    );
    await syncRepo.discardEntry('uid-3', reason: 'Salah input outlet');
    final afterDiscard = await db.getOutboxEntries(owner: testOwner);
    expect(afterDiscard.where((e) => e.opUuid == 'uid-3'), isEmpty);
    final discardLog = afterDiscard.firstWhere(
      (e) =>
          e.opType == 'queue_action' &&
          (jsonDecode(e.payloadJson) as Map)['action'] == 'discard',
    );
    final discardPayload =
        jsonDecode(discardLog.payloadJson) as Map<String, dynamic>;
    expect(discardPayload['action'], 'discard');
    expect(discardPayload['op_type'], 'sales_order');
    expect(discardPayload['op_uuid'], 'uid-3');
    expect(discardPayload['reason'], 'Salah input outlet');
    expect((discardPayload['local_value'] as Map)['customer'], 'CUST-1');
    expect(afterDiscard, hasLength(3));
  });

  test('retry dengan backoff lalu failed setelah maxRetries', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'sales_order',
      payload: _payload('uid-4'),
      opUuid: 'uid-4',
    );
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          failed: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: 'sales_order',
                status: 'failed',
                message: 'Item tidak valid',
              ),
          ],
        );

    await syncRepo.pushOutbox(maxRetries: 2);
    var entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'pending');
    expect(entries.single.attempts, 1);
    expect(entries.single.lastError, 'Item tidak valid');
    expect(entries.single.nextAttemptAt, isNotNull);

    // Belum jatuh tempo -> tidak ada yang dikirim.
    final notDue = await syncRepo.pushOutbox(maxRetries: 2);
    expect(notDue.entriesProcessed, 0);

    await db.updateOutboxEntry(
      'uid-4',
      nextAttemptAt: Value(DateTime.now().subtract(const Duration(seconds: 1))), owner: testOwner, );
    await syncRepo.pushOutbox(maxRetries: 2);
    entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'failed');
    expect(entries.single.attempts, 2);

    await syncRepo.retryEntry('uid-4');
    entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'pending');
    expect(entries.single.attempts, 0);
    expect(entries.single.lastError, isNull);
    expect(entries.single.nextAttemptAt, isNull);
  });

  test('network error saat push mempertahankan antrean pending', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'sales_order',
      payload: _payload('uid-5'),
      opUuid: 'uid-5',
    );
    api.pushError = const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    final report = await syncRepo.pushOutbox(maxRetries: 3);
    expect(report.networkError, 'Tidak dapat terhubung ke server.');
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'pending');
    expect(entries.single.attempts, 1);
    expect(entries.single.lastError, 'Tidak dapat terhubung ke server.');
    expect(api.logs, isEmpty);
  });

  test('pull master mengisi cache katalog, stok, warehouse, order dan outlet', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final syncedAt = DateTime(2026, 2, 1, 7);
    api.pullResult = SyncPullData(
      serverTime: syncedAt,
      stockSyncedAt: syncedAt,
      customers: const [
        Outlet(name: 'CUST-1', customerName: 'Toko Makmur', territory: 'Area A'),
      ],
      items: const [
        CatalogItem(
          itemCode: 'A1',
          itemName: 'Kopi Bubuk',
          stockUom: 'Nos',
          barcodes: [ItemBarcodeInfo(barcode: '899A1', uom: 'Nos')],
          uoms: [ItemUomInfo(uom: 'Nos', conversionFactor: 1)],
        ),
      ],
      warehouses: const [
        WarehouseInfo(name: 'WH-A', warehouseName: 'Gudang A', company: 'PP'),
      ],
      stockSnapshot: const [
        StockSnapshotRow(
          itemCode: 'A1',
          warehouse: 'WH-A',
          actualQty: 10,
          reservedQty: 3,
          availableQty: 7,
          projectedQty: 7,
        ),
      ],
      salesOrders: [
        SalesOrder(
          name: 'SAL-ORD-0001',
          customer: 'CUST-1',
          customerName: 'Toko Makmur',
          grandTotal: 18000,
          status: 'Draft',
          docstatus: 0,
        ),
      ],
    );

    final pulled = await syncRepo.pullMasters();
    expect(pulled.items.single.itemCode, 'A1');
    expect((await db.getCachedCatalogItems(owner: testOwner)).single.itemName, 'Kopi Bubuk');
    expect((await db.getCachedWarehouses(owner: testOwner)).single.name, 'WH-A');
    expect((await db.getCachedStockSnapshots(owner: testOwner)).single.availableQty, 7);
    expect((await db.getCachedOrders(owner: testOwner)).single.name, 'SAL-ORD-0001');
    expect((await db.getCachedOutlets(owner: testOwner)).single.customerName, 'Toko Makmur');
    expect(await db.getKv('sync_masters_at', owner: testOwner, ), isNotNull);

    // Setelah pull, mode offline dapat menampilkan katalog + stok snapshot.
    api.stockSearchError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    final stockRepo = StockRepository(api, db, testOwner);
    final offline = await stockRepo.search(query: 'kopi', customer: 'CUST-1');
    expect(offline.fromCache, isTrue);
    expect(offline.items.single.itemCode, 'A1');
    expect(offline.items.single.stock?.availableQty, 7);
    expect(offline.syncedAt, syncedAt);
  });

  test('pull penuh setelah migrasi mengganti katalog dan menandai order review', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheCatalogItems(
      const [CatalogItem(itemCode: 'OLD', itemName: 'Item Lama')], owner: testOwner, );
    await db.setKv(catalogFullRefreshPendingKey, '1', owner: testOwner, );
    await syncRepo.enqueue(
      opType: 'sales_order',
      payload: _payload('uid-review'),
      opUuid: 'uid-review',
    );
    final syncedAt = DateTime(2026, 2, 2, 8);
    api.pullResult = SyncPullData(
      serverTime: syncedAt,
      stockSyncedAt: syncedAt,
      items: const [
        CatalogItem(
          itemCode: 'A1',
          itemName: 'Kopi Bubuk',
          disabled: true,
        ),
      ],
    );

    await syncRepo.pullMasters();

    expect(await db.getCachedCatalogItems(owner: testOwner), isEmpty);
    expect(await db.getKv(catalogFullRefreshPendingKey, owner: testOwner, ), '0');

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'review');
    expect(entries.single.lastError, contains('A1'));
    expect(entries.single.payloadJson, contains('"item_code":"A1"'));
    expect(await db.getDueOutboxEntries(DateTime.now(), owner: testOwner, ), isEmpty);

    await syncRepo.pushOutbox();
    expect(api.lastPushOperations, isNull);
    expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));
  });

  test('update draft offline masuk antrean dan list/detail fallback cache', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final orderRepo = OrderRepository(api, db, syncRepo, testOwner);

    api.ordersResult = const [
      SalesOrder(
        name: 'SAL-ORD-0005',
        customer: 'CUST-1',
        customerName: 'Toko Makmur',
        status: 'Draft',
        docstatus: 0,
        grandTotal: 18000,
      ),
    ];
    final onlineList = await orderRepo.listOrders();
    expect(onlineList.fromCache, isFalse);
    expect(onlineList.orders.single.name, 'SAL-ORD-0005');

    api.ordersError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    final offlineList = await orderRepo.listOrders();
    expect(offlineList.fromCache, isTrue);
    expect(offlineList.orders.single.name, 'SAL-ORD-0005');

    api.detailError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    final offlineDetail = await orderRepo.detail('SAL-ORD-0005');
    expect(offlineDetail.fromCache, isTrue);
    expect(offlineDetail.result.order.name, 'SAL-ORD-0005');

    api.updateDraftError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          success: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: op['type'] as String,
                status: 'success',
                data: {
                  'order': {
                    'name': 'SAL-ORD-0005',
                    'customer': 'CUST-1',
                    'docstatus': 0,
                    'status': 'Draft',
                    'grand_total': 45000,
                  },
                },
              ),
          ],
        );
    final outcome = await orderRepo.updateDraft({
      'name': 'SAL-ORD-0005',
      'items': [
        {'item_code': 'A1', 'qty': 5, 'uom': 'Nos'},
      ],
    });
    expect(outcome.isSynced, isTrue);
    expect(outcome.orderResult?.order.grandTotal, 45000);
    expect(api.lastPushOperations?.single['type'], 'sales_order_update');
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.opType, 'sales_order_update');
    expect(entries.single.status, 'synced');

    final credit = await orderRepo.creditStatus('CUST-1');
    expect(credit.creditLimit, 50000);
    expect(credit.remaining, 40000);
  });

  test('pull master mengulang halaman outlet dan item sampai habis', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final outlets = [
      for (var i = 0; i < 450; i++)
        Outlet(name: 'CUST-$i', customerName: 'Outlet $i'),
    ];
    final items = [
      for (var i = 0; i < 1200; i++)
        CatalogItem(itemCode: 'ITEM-$i', itemName: 'Item $i'),
    ];
    api.pullPageHandler = (customerCursor, itemCursor) {
      final customerOffset = int.tryParse(customerCursor ?? '') ?? 0;
      final itemOffset = int.tryParse(itemCursor ?? '') ?? 0;
      final customerPage = outlets.skip(customerOffset).take(200).toList();
      final itemPage = items.skip(itemOffset).take(1000).toList();
      final nextCustomer = customerOffset + customerPage.length;
      final nextItem = itemOffset + itemPage.length;
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        customers: customerPage,
        items: itemPage,
        hasMoreCustomers: nextCustomer < outlets.length,
        hasMoreItems: nextItem < items.length,
        nextCustomerCursor: customerPage.isEmpty ? null : '$nextCustomer',
        nextItemCursor: itemPage.isEmpty ? null : '$nextItem',
      );
    };

    await syncRepo.pullMasters();

    expect(await db.getCachedOutlets(owner: testOwner), hasLength(450));
    expect(await db.getCachedCatalogItems(owner: testOwner), hasLength(1200));
    expect(api.pullCalls, [
      (null, null),
      ('200', '1000'),
      ('400', '1200'),
    ]);
    expect(await db.getKv(pullCustomerCursorKey, owner: testOwner), '');
    expect(await db.getKv(pullItemCursorKey, owner: testOwner), '');
    expect(await db.getKv('sync_masters_at', owner: testOwner), isNotNull);
  });

  test(
    'cursor pull hanya disimpan setelah halaman tertulis dan pull dilanjutkan',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSfaApi();
      final syncRepo = SyncRepository(api, db, testOwner);
      await db.cacheCatalogItems(
        const [CatalogItem(itemCode: 'OLD', itemName: 'Item Lama')],
        owner: testOwner,
      );
      await db.setKv(catalogFullRefreshPendingKey, '1', owner: testOwner);
      final outlets = [
        for (var i = 0; i < 5; i++)
          Outlet(name: 'CUST-$i', customerName: 'Outlet $i'),
      ];
      final items = [
        for (var i = 0; i < 5; i++)
          CatalogItem(itemCode: 'ITEM-$i', itemName: 'Item $i'),
      ];
      var failSecondPage = false;
      api.pullPageHandler = (customerCursor, itemCursor) {
        if (failSecondPage && customerCursor != null) {
          throw const ApiException(
            message: 'Tidak dapat terhubung ke server.',
            kind: ApiErrorKind.network,
          );
        }
        final customerOffset = int.tryParse(customerCursor ?? '') ?? 0;
        final itemOffset = int.tryParse(itemCursor ?? '') ?? 0;
        final customerPage = outlets.skip(customerOffset).take(2).toList();
        final itemPage = items.skip(itemOffset).take(3).toList();
        final nextCustomer = customerOffset + customerPage.length;
        final nextItem = itemOffset + itemPage.length;
        return SyncPullData(
          serverTime: DateTime(2027, 1, 1),
          customers: customerPage,
          items: itemPage,
          hasMoreCustomers: nextCustomer < outlets.length,
          hasMoreItems: nextItem < items.length,
          nextCustomerCursor: customerPage.isEmpty ? null : '$nextCustomer',
          nextItemCursor: itemPage.isEmpty ? null : '$nextItem',
        );
      };
      failSecondPage = true;
      await expectLater(syncRepo.pullMasters(), throwsA(isA<ApiException>()));
      failSecondPage = false;

      // Halaman pertama sudah tertulis, cursor tersimpan, master belum ditandai selesai.
      expect(await db.getCachedOutlets(owner: testOwner), hasLength(2));
      expect(await db.getCachedCatalogItems(owner: testOwner), hasLength(3));
      expect(await db.getKv(pullCustomerCursorKey, owner: testOwner), '2');
      expect(await db.getKv(pullItemCursorKey, owner: testOwner), '3');
      expect(await db.getKv('sync_masters_at', owner: testOwner), isNull);
      expect(
        await db.getKv(catalogFullRefreshPendingKey, owner: testOwner),
        '1',
      );

      api.pullCalls.clear();
      await syncRepo.pullMasters();

      expect(api.pullCalls.first, ('2', '3'));
      final cachedOutlets = await db.getCachedOutlets(owner: testOwner);
      final cachedItems = await db.getCachedCatalogItems(owner: testOwner);
      expect(cachedOutlets, hasLength(5));
      expect(cachedItems, hasLength(5));
      expect(
        cachedItems.where((e) => e.itemCode == 'OLD'),
        isEmpty,
        reason: 'katalog lama tidak boleh muncul kembali setelah resume',
      );
      expect(await db.getKv(pullCustomerCursorKey, owner: testOwner), '');
      expect(await db.getKv(pullItemCursorKey, owner: testOwner), '');
      expect(await db.getKv('sync_masters_at', owner: testOwner), isNotNull);
      expect(
        await db.getKv(catalogFullRefreshPendingKey, owner: testOwner),
        '0',
      );
    },
  );

  test('pull menghapus outlet nonaktif dan menandai antrean review', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheOutlets(
      const [
        Outlet(name: 'CUST-OLD', customerName: 'Outlet Nonaktif'),
        Outlet(name: 'CUST-KEEP', customerName: 'Outlet Aktif'),
      ],
      owner: testOwner,
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-old',
      payload: {'uuid': 'order-old', 'customer': 'CUST-OLD', 'items': const []},
    );
    await syncRepo.enqueue(
      opType: 'payment_entry_draft',
      opUuid: 'pay-old',
      payload: {'uuid': 'pay-old', 'customer': 'CUST-OLD', 'amount': 10000},
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-keep',
      payload: {
        'uuid': 'order-keep',
        'customer': 'CUST-KEEP',
        'items': const [],
      },
    );
    var page = 0;
    api.pullPageHandler = (customerCursor, itemCursor) {
      page += 1;
      if (page == 1) {
        return SyncPullData(
          serverTime: DateTime(2027, 1, 1),
          customers: const [
            Outlet(name: 'CUST-KEEP', customerName: 'Outlet Aktif'),
          ],
          hasMoreCustomers: true,
          nextCustomerCursor: '1',
          inactiveCustomers: const ['CUST-OLD'],
        );
      }
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        inactiveCustomers: const ['CUST-OLD'],
      );
    };

    await syncRepo.pullMasters();

    final cachedOutlets = await db.getCachedOutlets(owner: testOwner);
    expect(cachedOutlets.map((o) => o.name).toList(), ['CUST-KEEP']);
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(3));
    final byUuid = {for (final e in entries) e.opUuid: e};
    expect(byUuid['order-old']!.status, 'review');
    expect(byUuid['order-old']!.lastError, contains('CUST-OLD'));
    expect(byUuid['order-old']!.payloadJson, contains('CUST-OLD'));
    expect(byUuid['pay-old']!.status, 'review');
    expect(byUuid['order-keep']!.status, 'pending');
    expect(await db.activeOutboxCount(testOwner), 3);
  });

  test('outlet nonaktif tidak dihapus bila halaman pull gagal', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheOutlets(
      const [
        Outlet(name: 'CUST-OLD', customerName: 'Outlet Nonaktif'),
        Outlet(name: 'CUST-KEEP', customerName: 'Outlet Aktif'),
      ],
      owner: testOwner,
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-old',
      payload: {'uuid': 'order-old', 'customer': 'CUST-OLD', 'items': const []},
    );
    var failSecondPage = true;
    api.pullPageHandler = (customerCursor, itemCursor) {
      if (customerCursor != null && failSecondPage) {
        throw const ApiException(
          message: 'Tidak dapat terhubung ke server.',
          kind: ApiErrorKind.network,
        );
      }
      if (customerCursor == null) {
        return SyncPullData(
          serverTime: DateTime(2027, 1, 1),
          customers: const [
            Outlet(name: 'CUST-KEEP', customerName: 'Outlet Aktif'),
          ],
          hasMoreCustomers: true,
          nextCustomerCursor: '1',
          inactiveCustomers: const ['CUST-OLD'],
        );
      }
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        inactiveCustomers: const ['CUST-OLD'],
      );
    };

    await expectLater(
      syncRepo.pullMasters(),
      throwsA(isA<ApiException>()),
    );
    expect(
      (await db.getCachedOutlets(owner: testOwner)).map((o) => o.name),
      containsAll(['CUST-OLD', 'CUST-KEEP']),
    );
    expect((await db.getOutboxEntries(owner: testOwner)).single.status, 'pending');

    failSecondPage = false;
    await syncRepo.pullMasters();
    expect(
      (await db.getCachedOutlets(owner: testOwner)).map((o) => o.name).toList(),
      ['CUST-KEEP'],
    );
    final entry = (await db.getOutboxEntries(owner: testOwner)).single;
    expect(entry.status, 'review');
    expect(entry.lastError, contains('CUST-OLD'));
  });

  test('batch push maksimal 100 operasi dan titik lokasi tidak menunda pembayaran', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final locationUuids = [
      for (var i = 1; i <= 250; i++) 'loc-${i.toString().padLeft(3, '0')}',
    ];
    for (final uuid in locationUuids) {
      await syncRepo.enqueue(
        opType: 'location_point',
        opUuid: uuid,
        payload: {
          'point_uuid': uuid,
          'latitude': -5.14,
          'longitude': 119.43,
          'accuracy': 5,
          'recorded_at': '2027-01-02T01:00:00Z',
        },
      );
    }
    final paymentUuids = ['pay-1', 'pay-2', 'pay-3'];
    for (final uuid in paymentUuids) {
      await syncRepo.enqueue(
        opType: 'payment_entry_draft',
        opUuid: uuid,
        payload: {
          'uuid': uuid,
          'customer': 'CUST-1',
          'sales_invoice': 'ACC-SINV-1',
          'amount': 10000,
          'mode_of_payment': 'Cash',
        },
      );
    }
    final calls = <List<Map<String, dynamic>>>[];
    api.pushHandler = (ops) {
      calls.add(ops);
      return SyncPushResult(
        total: ops.length,
        success: ops.length,
        results: [
          for (final op in ops)
            SyncOperationResult(
              opUuid: op['op_uuid'] as String,
              type: op['type'] as String,
              status: 'success',
              data: op['type'] == 'payment_entry_draft'
                  ? {
                      'payment': {
                        'name': 'ACC-PAY-${op['op_uuid']}',
                        'uuid': op['op_uuid'],
                      },
                    }
                  : {'name': 'LOC-${op['op_uuid']}'},
            ),
        ],
      );
    };

    final report = await syncRepo.pushOutbox();

    expect(calls.every((call) => call.length <= 100), isTrue);
    expect(report.entriesProcessed, 253);
    expect(
      calls.first.map((op) => op['type']).toSet(),
      {'payment_entry_draft'},
    );
    expect(
      calls.first.map((op) => op['op_uuid']).toList(),
      paymentUuids,
    );
    final sentLocations = [
      for (final call in calls.skip(1))
        for (final op in call) op['op_uuid'] as String,
    ];
    expect(sentLocations, locationUuids);
    expect(
      calls.skip(1).map((call) => call.length).toList(),
      [100, 100, 50],
    );
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.every((e) => e.status == 'synced'), isTrue);
  });

  test('urutan transaksi dan absensi tetap terjaga saat batch dipecah 100', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final orderUuids = [
      for (var i = 1; i <= 150; i++) 'ord-${i.toString().padLeft(3, '0')}',
    ];
    for (final uuid in orderUuids) {
      await syncRepo.enqueue(
        opType: 'sales_order',
        opUuid: uuid,
        payload: {'uuid': uuid, 'customer': 'CUST-1', 'items': const []},
      );
    }
    await syncRepo.enqueue(
      opType: 'attendance_checkin',
      opUuid: 'absen-masuk',
      payload: {'uuid': 'absen-masuk', 'device_time': '2027-01-02T01:00:00Z'},
    );
    await syncRepo.enqueue(
      opType: 'attendance_checkout',
      opUuid: 'absen-pulang',
      payload: {'uuid': 'absen-pulang', 'device_time': '2027-01-02T09:00:00Z'},
    );
    final calls = <List<Map<String, dynamic>>>[];
    api.pushHandler = (ops) {
      calls.add(ops);
      return SyncPushResult(
        total: ops.length,
        success: ops.length,
        results: [
          for (final op in ops)
            SyncOperationResult(
              opUuid: op['op_uuid'] as String,
              type: op['type'] as String,
              status: 'success',
              data: const {'name': 'OK'},
            ),
        ],
      );
    };

    await syncRepo.pushOutbox();

    expect(calls.map((call) => call.length).toList(), [100, 52]);
    final flattened = [
      for (final call in calls)
        for (final op in call) op['op_uuid'] as String,
    ];
    expect(flattened, [...orderUuids, 'absen-masuk', 'absen-pulang']);
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.every((e) => e.status == 'synced'), isTrue);
  });

  test('entri failed karena batas 100 operasi dikembalikan ke pending sekali', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'old-limit',
      payload: {'uuid': 'old-limit', 'customer': 'CUST-1', 'items': const []},
    );
    await db.updateOutboxEntry(
      'old-limit',
      owner: testOwner,
      status: const Value('failed'),
      attempts: const Value(5),
      lastError: const Value('Maksimal 100 operasi per push.'),
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'other-failed',
      payload: {'uuid': 'other-failed', 'customer': 'CUST-1', 'items': const []},
    );
    await db.updateOutboxEntry(
      'other-failed',
      owner: testOwner,
      status: const Value('failed'),
      attempts: const Value(5),
      lastError: const Value('Item tidak valid'),
    );
    api.pushHandler = (ops) => SyncPushResult(
      total: ops.length,
      success: ops.length,
      results: [
        for (final op in ops)
          SyncOperationResult(
            opUuid: op['op_uuid'] as String,
            type: op['type'] as String,
            status: 'success',
            data: const {'name': 'OK'},
          ),
      ],
    );

    await syncRepo.pushOutbox();
    var entries = await db.getOutboxEntries(owner: testOwner);
    var byUuid = {for (final entry in entries) entry.opUuid: entry};
    expect(byUuid['old-limit']!.status, 'synced');
    expect(byUuid['other-failed']!.status, 'failed');
    expect(await db.getKv(outboxBatchLimitRequeueKey, owner: testOwner), '1');

    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'late-limit',
      payload: {'uuid': 'late-limit', 'customer': 'CUST-1', 'items': const []},
    );
    await db.updateOutboxEntry(
      'late-limit',
      owner: testOwner,
      status: const Value('failed'),
      attempts: const Value(5),
      lastError: const Value('Maksimal 100 operasi per push.'),
    );
    await syncRepo.pushOutbox();
    entries = await db.getOutboxEntries(owner: testOwner);
    byUuid = {for (final entry in entries) entry.opUuid: entry};
    expect(byUuid['late-limit']!.status, 'failed');
  });

  test('pull 1200 item dengan stok di dua halaman mengganti cache stok', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheStockSnapshots(
      const [
        StockSnapshotRow(
          itemCode: 'OLD-STOCK',
          warehouse: 'WH-OLD',
          actualQty: 1,
          reservedQty: 0,
          availableQty: 1,
          projectedQty: 1,
        ),
      ],
      owner: testOwner,
    );
    final items = [
      for (var i = 0; i < 1200; i++)
        CatalogItem(itemCode: 'ITEM-$i', itemName: 'Item $i'),
    ];
    List<StockSnapshotRow> stockFor(List<CatalogItem> page) => [
      for (final item in page)
        StockSnapshotRow(
          itemCode: item.itemCode,
          warehouse: 'WH-A',
          actualQty: 10,
          reservedQty: 2,
          availableQty: 8,
          projectedQty: 8,
        ),
    ];
    api.pullPageHandler = (customerCursor, itemCursor) {
      final offset = int.tryParse(itemCursor ?? '') ?? 0;
      final page = items.skip(offset).take(1000).toList();
      final next = offset + page.length;
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        stockSyncedAt: DateTime(2027, 1, 1),
        items: page,
        stockSnapshot: stockFor(page),
        hasMoreItems: next < items.length,
        nextItemCursor: page.isEmpty ? null : '$next',
      );
    };

    await syncRepo.pullMasters();

    expect(api.pullCalls, [(null, null), (null, '1000')]);
    final stock = await db.getCachedStockSnapshots(owner: testOwner);
    expect(stock, hasLength(1200));
    expect(stock.map((e) => e.itemCode), containsAll(['ITEM-0', 'ITEM-999', 'ITEM-1000', 'ITEM-1199']));
    expect(stock.any((e) => e.itemCode == 'OLD-STOCK'), isFalse);
    expect(await db.getKv(stockStageKey, owner: testOwner), '');
  });

  test('pull gagal di halaman 2 mempertahankan cache stok lalu melanjutkan', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheStockSnapshots(
      const [
        StockSnapshotRow(
          itemCode: 'OLD-STOCK',
          warehouse: 'WH-OLD',
          actualQty: 1,
          reservedQty: 0,
          availableQty: 1,
          projectedQty: 1,
        ),
      ],
      owner: testOwner,
    );
    final items = [
      for (var i = 0; i < 1200; i++)
        CatalogItem(itemCode: 'ITEM-$i', itemName: 'Item $i'),
    ];
    var failSecondPage = true;
    api.pullPageHandler = (customerCursor, itemCursor) {
      final offset = int.tryParse(itemCursor ?? '') ?? 0;
      if (offset >= 1000 && failSecondPage) {
        throw const ApiException(
          message: 'Tidak dapat terhubung ke server.',
          kind: ApiErrorKind.network,
        );
      }
      final page = items.skip(offset).take(1000).toList();
      final next = offset + page.length;
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        stockSyncedAt: DateTime(2027, 1, 1),
        items: page,
        stockSnapshot: [
          for (final item in page)
            StockSnapshotRow(
              itemCode: item.itemCode,
              warehouse: 'WH-A',
              actualQty: 10,
              availableQty: 10,
              projectedQty: 10,
            ),
        ],
        hasMoreItems: next < items.length,
        nextItemCursor: page.isEmpty ? null : '$next',
      );
    };

    await expectLater(syncRepo.pullMasters(), throwsA(isA<ApiException>()));
    final afterFailure = await db.getCachedStockSnapshots(owner: testOwner);
    expect(afterFailure.map((e) => e.itemCode).toList(), ['OLD-STOCK']);

    failSecondPage = false;
    api.pullCalls.clear();
    await syncRepo.pullMasters();

    expect(api.pullCalls.first, (null, '1000'));
    final stock = await db.getCachedStockSnapshots(owner: testOwner);
    expect(stock, hasLength(1200));
    expect(stock.any((e) => e.itemCode == 'ITEM-0'), isTrue);
    expect(stock.any((e) => e.itemCode == 'ITEM-1199'), isTrue);
    expect(stock.any((e) => e.itemCode == 'OLD-STOCK'), isFalse);
    expect(await db.getKv(stockStageKey, owner: testOwner), '');
  });

  test('pull dengan cursor tersimpan tetap mengambil data pelengkap', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheCatalogItems(
      const [CatalogItem(itemCode: 'ITEM-OFF', itemName: 'Item Nonaktif')],
      owner: testOwner,
    );
    await db.cacheWarehouses(
      const [WarehouseInfo(name: 'WH-OLD', warehouseName: 'Gudang Lama')],
      owner: testOwner,
    );
    await db.setKv(pullCustomerCursorKey, '2', owner: testOwner);
    await db.setKv(pullItemCursorKey, '3', owner: testOwner);
    api.pullPageHandler = (customerCursor, itemCursor) {
      final includeExtras = api.pullIncludeExtras.last == true;
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        warehouses: includeExtras
            ? const [
                WarehouseInfo(name: 'WH-RESUME', warehouseName: 'Gudang Baru'),
              ]
            : const [],
        pricingRules: includeExtras
            ? const [PromoRuleInfo(name: 'PROMO-RESUME', title: 'Promo')]
            : const [],
        salesOrders: includeExtras
            ? const [
                SalesOrder(
                  name: 'SAL-RESUME',
                  customer: 'CUST-1',
                  grandTotal: 10000,
                ),
              ]
            : const [],
        inactiveItemCodes: includeExtras ? const ['ITEM-OFF'] : const [],
      );
    };

    final pulled = await syncRepo.pullMasters();

    expect(api.pullCalls, [('2', '3')]);
    expect(api.pullIncludeExtras, [true]);
    expect(pulled.warehouses.single.name, 'WH-RESUME');
    expect(pulled.pricingRules.single.name, 'PROMO-RESUME');
    expect(
      (await db.getCachedWarehouses(owner: testOwner)).map((e) => e.name),
      ['WH-RESUME'],
    );
    expect(
      (await db.getCachedOrders(owner: testOwner)).map((e) => e.name),
      ['SAL-RESUME'],
    );
    expect(await db.getCachedCatalogItems(owner: testOwner), isEmpty);
  });

  test('pull terputus di halaman 2 lalu lanjutkan mengambil data pelengkap', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    var failSecondPage = true;
    api.pullPageHandler = (customerCursor, itemCursor) {
      final includeExtras = api.pullIncludeExtras.last == true;
      if (customerCursor == '2' && failSecondPage) {
        throw const ApiException(
          message: 'Tidak dapat terhubung ke server.',
          kind: ApiErrorKind.network,
        );
      }
      if (customerCursor == null) {
        return SyncPullData(
          serverTime: DateTime(2027, 1, 1),
          stockSyncedAt: DateTime(2027, 1, 1),
          customers: const [
            Outlet(name: 'CUST-1', customerName: 'Outlet 1'),
            Outlet(name: 'CUST-2', customerName: 'Outlet 2'),
          ],
          stockSnapshot: const [
            StockSnapshotRow(
              itemCode: 'ITEM-1',
              warehouse: 'WH-A',
              actualQty: 5,
              availableQty: 5,
              projectedQty: 5,
            ),
          ],
          warehouses: includeExtras
              ? const [
                  WarehouseInfo(name: 'WH-A', warehouseName: 'Gudang A'),
                ]
              : const [],
          pricingRules: includeExtras
              ? const [PromoRuleInfo(name: 'PROMO-1', title: 'Promo')]
              : const [],
          salesOrders: includeExtras
              ? const [
                  SalesOrder(
                    name: 'SAL-1',
                    customer: 'CUST-1',
                    grandTotal: 20000,
                  ),
                ]
              : const [],
          inactiveItemCodes: includeExtras ? const ['ITEM-OFF'] : const [],
          hasMoreCustomers: true,
          nextCustomerCursor: '2',
        );
      }
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        stockSyncedAt: DateTime(2027, 1, 1),
        customers: const [Outlet(name: 'CUST-3', customerName: 'Outlet 3')],
        stockSnapshot: const [
          StockSnapshotRow(
            itemCode: 'ITEM-2',
            warehouse: 'WH-A',
            actualQty: 7,
            availableQty: 7,
            projectedQty: 7,
          ),
        ],
        warehouses: includeExtras
            ? const [WarehouseInfo(name: 'WH-A', warehouseName: 'Gudang A')]
            : const [],
        pricingRules: includeExtras
            ? const [PromoRuleInfo(name: 'PROMO-1', title: 'Promo')]
            : const [],
        salesOrders: includeExtras
            ? const [
                SalesOrder(
                  name: 'SAL-1',
                  customer: 'CUST-1',
                  grandTotal: 20000,
                ),
              ]
            : const [],
        inactiveItemCodes: includeExtras ? const ['ITEM-OFF'] : const [],
        hasMoreCustomers: false,
        nextCustomerCursor: '3',
      );
    };

    await expectLater(syncRepo.pullMasters(), throwsA(isA<ApiException>()));
    expect(api.pullIncludeExtras, [true, false]);
    expect(await db.getKv(pullCustomerCursorKey, owner: testOwner), '2');
    failSecondPage = false;
    api.pullIncludeExtras.clear();

    final pulled = await syncRepo.pullMasters();

    expect(api.pullIncludeExtras, [true]);
    expect(api.pullCalls.last, ('2', null));
    expect(pulled.warehouses.single.name, 'WH-A');
    expect(pulled.pricingRules.single.name, 'PROMO-1');
    expect(pulled.inactiveItemCodes, ['ITEM-OFF']);
    expect(
      (await db.getCachedWarehouses(owner: testOwner)).map((e) => e.name),
      ['WH-A'],
    );
    expect(
      (await db.getCachedOrders(owner: testOwner)).map((e) => e.name),
      ['SAL-1'],
    );
    expect(await db.getCachedStockSnapshots(owner: testOwner), hasLength(2));
    expect(
      (await db.getCachedOutlets(owner: testOwner)).map((e) => e.name).toSet(),
      {'CUST-1', 'CUST-2', 'CUST-3'},
    );
  });

  test('refresh katalog penuh mengulang dari halaman pertama bila belum diganti', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheCatalogItems(
      const [CatalogItem(itemCode: 'OLD', itemName: 'Item Lama')],
      owner: testOwner,
    );
    await db.setKv(catalogFullRefreshPendingKey, '1', owner: testOwner);
    await db.setKv(pullCustomerCursorKey, '9', owner: testOwner);
    await db.setKv(pullItemCursorKey, '9', owner: testOwner);
    final newItems = [
      for (var i = 1; i <= 3; i++)
        CatalogItem(itemCode: 'NEW-$i', itemName: 'Item Baru $i'),
    ];
    api.pullPageHandler = (customerCursor, itemCursor) {
      final offset = int.tryParse(itemCursor ?? '') ?? 0;
      final page = newItems.skip(offset).take(2).toList();
      final next = offset + page.length;
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        items: page,
        hasMoreItems: next < newItems.length,
        nextItemCursor: page.isEmpty ? null : '$next',
      );
    };

    await syncRepo.pullMasters();

    expect(api.pullCalls.first, (null, null));
    expect(api.pullIncludeExtras.first, isTrue);
    expect(api.pullCalls, [(null, null), (null, '2')]);
    final cached = await db.getCachedCatalogItems(owner: testOwner);
    expect(cached.map((e) => e.itemCode).toList()..sort(), ['NEW-1', 'NEW-2', 'NEW-3']);
    expect(await db.getKv(catalogFullRefreshPendingKey, owner: testOwner), '0');
    expect(await db.getKv(catalogReplaceDoneKey, owner: testOwner), '');
  });

  test('refresh katalog penuh tidak ditandai selesai saat pull gagal', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheCatalogItems(
      const [CatalogItem(itemCode: 'OLD', itemName: 'Item Lama')],
      owner: testOwner,
    );
    await db.setKv(catalogFullRefreshPendingKey, '1', owner: testOwner);
    api.pullError = const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );

    await expectLater(syncRepo.pullMasters(), throwsA(isA<ApiException>()));

    expect(
      (await db.getCachedCatalogItems(owner: testOwner)).single.itemCode,
      'OLD',
    );
    expect(await db.getKv(catalogFullRefreshPendingKey, owner: testOwner), '1');
  });

  test('pull penuh menghapus outlet basi dari cache dan menandai antrean review', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheOutlets(
      const [
        Outlet(name: 'STALE-1', customerName: 'Outlet Basi'),
        Outlet(name: 'KEEP-1', customerName: 'Outlet Tetap'),
      ],
      owner: testOwner,
    );
    await db.cacheOutletDetail(
      const OutletDetail(
        outlet: Outlet(name: 'STALE-1', customerName: 'Outlet Basi'),
      ),
      owner: testOwner,
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-stale',
      payload: {'uuid': 'order-stale', 'customer': 'STALE-1', 'items': const []},
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-keep',
      payload: {'uuid': 'order-keep', 'customer': 'KEEP-1', 'items': const []},
    );
    api.pullPageHandler = (customerCursor, itemCursor) {
      if (customerCursor == null) {
        return SyncPullData(
          serverTime: DateTime(2027, 1, 1),
          customers: const [
            Outlet(name: 'KEEP-1', customerName: 'Outlet Tetap'),
          ],
          hasMoreCustomers: true,
          nextCustomerCursor: '1',
        );
      }
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        customers: const [
          Outlet(name: 'KEEP-2', customerName: 'Outlet Tetap 2'),
        ],
      );
    };

    await syncRepo.pullMasters();

    final cached = await db.getCachedOutlets(owner: testOwner);
    expect(cached.map((e) => e.name).toSet(), {'KEEP-1', 'KEEP-2'});
    expect(await db.getCachedOutletDetail('STALE-1', owner: testOwner), isNull);
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(2));
    final byUuid = {for (final e in entries) e.opUuid: e};
    expect(byUuid['order-stale']!.status, 'review');
    expect(byUuid['order-stale']!.lastError, contains('STALE-1'));
    expect(byUuid['order-stale']!.payloadJson, contains('STALE-1'));
    expect(byUuid['order-keep']!.status, 'pending');
    expect(await db.getKv(outletSyncCycleKey, owner: testOwner), '');
  });

  test('pull gagal tidak menghapus outlet basi dan resume memakai id siklus sama', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheOutlets(
      const [
        Outlet(name: 'STALE-1', customerName: 'Outlet Basi'),
        Outlet(name: 'KEEP-1', customerName: 'Outlet Tetap'),
      ],
      owner: testOwner,
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-stale',
      payload: {'uuid': 'order-stale', 'customer': 'STALE-1', 'items': const []},
    );
    var failSecondPage = true;
    api.pullPageHandler = (customerCursor, itemCursor) {
      if (customerCursor == null) {
        return SyncPullData(
          serverTime: DateTime(2027, 1, 1),
          customers: const [
            Outlet(name: 'KEEP-1', customerName: 'Outlet Tetap'),
          ],
          hasMoreCustomers: true,
          nextCustomerCursor: '1',
        );
      }
      if (failSecondPage) {
        throw const ApiException(
          message: 'Tidak dapat terhubung ke server.',
          kind: ApiErrorKind.network,
        );
      }
      return SyncPullData(
        serverTime: DateTime(2027, 1, 1),
        customers: const [
          Outlet(name: 'KEEP-2', customerName: 'Outlet Tetap 2'),
        ],
      );
    };

    await expectLater(syncRepo.pullMasters(), throwsA(isA<ApiException>()));
    expect(
      (await db.getCachedOutlets(owner: testOwner)).map((e) => e.name).toSet(),
      {'STALE-1', 'KEEP-1'},
    );
    expect(await db.getKv(outletSyncCycleKey, owner: testOwner), isNotEmpty);
    expect((await db.getOutboxEntries(owner: testOwner)).single.status, 'pending');

    failSecondPage = false;
    api.pullCalls.clear();
    await syncRepo.pullMasters();

    expect(api.pullCalls.first, ('1', null));
    expect(
      (await db.getCachedOutlets(owner: testOwner)).map((e) => e.name).toSet(),
      {'KEEP-1', 'KEEP-2'},
    );
    final entry = (await db.getOutboxEntries(owner: testOwner)).single;
    expect(entry.status, 'review');
    expect(entry.lastError, contains('STALE-1'));
    expect(await db.getKv(outletSyncCycleKey, owner: testOwner), '');
  });

  test('pull dengan cursor lama tanpa id siklus tidak menghapus outlet cache', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.cacheOutlets(
      const [
        Outlet(name: 'STALE-1', customerName: 'Outlet Basi'),
        Outlet(name: 'KEEP-1', customerName: 'Outlet Tetap'),
      ],
      owner: testOwner,
    );
    await db.setKv(pullCustomerCursorKey, '2', owner: testOwner);
    await db.setKv(pullItemCursorKey, '3', owner: testOwner);
    api.pullPageHandler = (customerCursor, itemCursor) => SyncPullData(
      serverTime: DateTime(2027, 1, 1),
      customers: const [Outlet(name: 'KEEP-2', customerName: 'Outlet Baru')],
    );

    await syncRepo.pullMasters();

    expect(
      (await db.getCachedOutlets(owner: testOwner)).map((e) => e.name).toSet(),
      {'STALE-1', 'KEEP-1', 'KEEP-2'},
    );
    expect(await db.getKv(outletSyncCycleKey, owner: testOwner), '');
  });

  test('SyncPullData memetakan keputusan antrean dari server', () {
    final data = SyncPullData.fromJson({
      'queue_decisions': [
        {
          'action_uuid': 'act-1',
          'transaction_type': 'payment_entry_draft',
          'transaction_uuid': 'pay-1',
          'decision': 'Sudah Dicatat',
          'decision_reference': 'ACC-PAY-0001',
          'decision_reason': 'Sudah dicatat manual',
          'reason': 'Sesi canvass sudah ditutup.',
          'decided_by': 'manager@example.test',
          'decided_at': '2027-01-02 10:00:00',
        },
      ],
    });
    final decision = data.queueDecisions.single;
    expect(decision.actionUuid, 'act-1');
    expect(decision.transactionType, 'payment_entry_draft');
    expect(decision.transactionUuid, 'pay-1');
    expect(decision.decision, 'Sudah Dicatat');
    expect(decision.reference, 'ACC-PAY-0001');
    expect(decision.reason, 'Sudah dicatat manual');
    expect(decision.rejectionReason, 'Sesi canvass sudah ditutup.');
    expect(decision.decidedBy, 'manager@example.test');
    expect(decision.decidedAt, isNotNull);
  });

  test('keputusan server mengarsipkan entri tanpa menghapus dan tanpa keputusan tetap aktif', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'payment_entry_draft',
      opUuid: 'pay-dec',
      payload: {
        'uuid': 'pay-dec',
        'customer': 'CUST-1',
        'session': 'CS-1',
        'amount': 10000,
      },
    );
    await db.updateOutboxEntry(
      'pay-dec',
      owner: testOwner,
      status: const Value('failed'),
      attempts: const Value(5),
      lastError: const Value('Sesi canvass sudah ditutup.'),
    );
    await syncRepo.enqueue(
      opType: 'canvass_invoice',
      opUuid: 'inv-open',
      payload: {
        'uuid': 'inv-open',
        'customer': 'CUST-1',
        'session': 'CS-1',
        'items': const [],
      },
    );
    await db.updateOutboxEntry(
      'inv-open',
      owner: testOwner,
      status: const Value('review'),
      lastError: const Value('Sesi canvass sudah ditutup.'),
    );
    api.pullPageHandler = (customerCursor, itemCursor) => SyncPullData(
      queueDecisions: const [
        QueueDecision(
          actionUuid: 'act-pay',
          transactionType: 'payment_entry_draft',
          transactionUuid: 'pay-dec',
          decision: 'Sudah Dicatat',
          reference: 'ACC-PAY-9',
          reason: 'Sudah dicatat manual',
          decidedBy: 'manager@example.test',
        ),
      ],
    );

    await syncRepo.pullMasters();

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(2));
    final byUuid = {for (final e in entries) e.opUuid: e};
    final archived = byUuid['pay-dec']!;
    expect(archived.status, 'archived');
    expect(archived.payloadJson, contains('CS-1'));
    expect(archived.lastError, contains('Sudah Dicatat'));
    expect(archived.lastError, contains('ACC-PAY-9'));
    expect(archived.lastError, contains('Sudah dicatat manual'));
    expect(archived.serverName, 'ACC-PAY-9');
    expect(byUuid['inv-open']!.status, 'review');
    expect(await db.activeOutboxCount(testOwner), 1);

    api.pushHandler = (ops) => SyncPushResult(
      total: ops.length,
      success: ops.length,
      results: [
        for (final op in ops)
          SyncOperationResult(
            opUuid: op['op_uuid'] as String,
            type: op['type'] as String,
            status: 'success',
            data: const {'name': 'OK'},
          ),
      ],
    );
    final push = await syncRepo.pushOutbox();
    expect(push.entriesProcessed, 0);
    expect(api.lastPushOperations, isNull);
    expect(await db.getOutboxEntries(owner: testOwner), hasLength(2));
  });

  test('keputusan ditolak mengarsipkan semua jenis transaksi terlindungi', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    const types = [
      'payment_entry_draft',
      'canvass_invoice',
      'canvass_return',
      'canvass_payment',
      'visit_checkin',
      'visit_checkout',
      'attendance_checkin',
      'attendance_checkout',
    ];
    for (var i = 0; i < types.length; i++) {
      final type = types[i];
      final uuid = 'tx-$type';
      await syncRepo.enqueue(
        opType: type,
        opUuid: uuid,
        payload: {'uuid': uuid, 'customer': 'CUST-1'},
      );
      await db.updateOutboxEntry(
        uuid,
        owner: testOwner,
        status: Value(i.isEven ? 'review' : 'failed'),
        lastError: const Value('Ditolak server'),
      );
    }
    api.pullPageHandler = (customerCursor, itemCursor) => SyncPullData(
      queueDecisions: [
        for (final type in types)
          QueueDecision(
            actionUuid: 'act-$type',
            transactionType: type,
            transactionUuid: 'tx-$type',
            decision: 'Ditolak',
            reference: 'REF-$type',
            reason: 'Ditolak server',
          ),
      ],
    );

    await syncRepo.pullMasters();

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(types.length));
    for (final entry in entries) {
      expect(entry.status, 'archived', reason: entry.opType);
      expect(entry.lastError, contains('Diarsipkan (Ditolak)'));
      expect(entry.lastError, contains('REF-${entry.opType}'));
      expect(entry.payloadJson, contains(entry.opUuid));
    }
    expect(await db.activeOutboxCount(testOwner), 0);
  });

  test('entri yang bergantung pada entri diarsipkan ditandai review tanpa dihapus', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'visit_checkin',
      opUuid: 'visit-a',
      payload: {'uuid': 'visit-a', 'customer': 'CUST-A'},
    );
    await db.updateOutboxEntry(
      'visit-a',
      owner: testOwner,
      status: const Value('review'),
      lastError: const Value('Ditolak server'),
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-a',
      payload: {
        'uuid': 'order-a',
        'customer': 'CUST-A',
        'store_visit': 'visit-a',
        'items': const [],
      },
    );
    await syncRepo.enqueue(
      opType: 'visit_checkout',
      opUuid: 'checkout-a',
      payload: {
        'uuid': 'visit-a',
        'latitude': -5.14,
        'longitude': 119.43,
      },
    );
    api.pullPageHandler = (customerCursor, itemCursor) => SyncPullData(
      queueDecisions: const [
        QueueDecision(
          actionUuid: 'act-visit',
          transactionType: 'visit_checkin',
          transactionUuid: 'visit-a',
          decision: 'Ditolak',
          reference: 'REF-V',
          reason: 'Kunjungan ditolak server',
        ),
      ],
    );

    await syncRepo.pullMasters();

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(3));
    final byUuid = {for (final e in entries) e.opUuid: e};
    expect(byUuid['visit-a']!.status, 'archived');
    for (final uuid in const ['order-a', 'checkout-a']) {
      final entry = byUuid[uuid]!;
      expect(entry.status, 'review', reason: uuid);
      expect(entry.lastError, contains('Entri terkait diarsipkan'));
      expect(entry.lastError, contains('REF-V'));
      expect(entry.lastError, contains('Perlu ditinjau'));
      expect(entry.payloadJson, contains(uuid == 'order-a' ? 'order-a' : 'visit-a'));
    }
    expect(await db.activeOutboxCount(testOwner), 2);
  });

  test('keputusan ditunda saat pull terputus lalu diarsipkan setelah resume', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'canvass_invoice',
      opUuid: 'inv-pull-fail',
      payload: {'uuid': 'inv-pull-fail', 'customer': 'CUST-1'},
    );
    await db.updateOutboxEntry(
      'inv-pull-fail',
      owner: testOwner,
      status: const Value('review'),
      lastError: const Value('Ditolak server'),
    );
    var failSecondPage = true;
    const decision = QueueDecision(
      actionUuid: 'act-inv',
      transactionType: 'canvass_invoice',
      transactionUuid: 'inv-pull-fail',
      decision: 'Ditolak',
      reference: 'REF-INV',
      reason: 'Ditolak server',
    );
    api.pullPageHandler = (customerCursor, itemCursor) {
      final includeExtras = api.pullIncludeExtras.last == true;
      if (customerCursor == null) {
        return SyncPullData(
          hasMoreCustomers: true,
          nextCustomerCursor: '1',
          queueDecisions: includeExtras ? const [decision] : const [],
        );
      }
      if (failSecondPage) {
        throw const ApiException(
          message: 'Tidak dapat terhubung ke server.',
          kind: ApiErrorKind.network,
        );
      }
      return SyncPullData(
        queueDecisions: includeExtras ? const [decision] : const [],
      );
    };

    await expectLater(syncRepo.pullMasters(), throwsA(isA<ApiException>()));
    expect(
      (await db.getOutboxEntries(owner: testOwner)).single.status,
      'review',
    );

    failSecondPage = false;
    api.pullIncludeExtras.clear();
    await syncRepo.pullMasters();

    expect(api.pullIncludeExtras.first, isTrue);
    final entry = (await db.getOutboxEntries(owner: testOwner)).single;
    expect(entry.status, 'archived');
    expect(entry.lastError, contains('REF-INV'));
    expect(await db.activeOutboxCount(testOwner), 0);
  });

  test('push yang mengembalikan keputusan final mengarsipkan entri tanpa eksekusi ulang', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'canvass_invoice',
      opUuid: 'inv-dec-push',
      payload: {
        'uuid': 'inv-dec-push',
        'customer': 'CUST-1',
        'session': 'CS-1',
        'items': const [],
      },
    );
    final calls = <List<Map<String, dynamic>>>[];
    api.pushHandler = (ops) {
      calls.add(ops);
      return SyncPushResult(
        total: ops.length,
        failed: ops.length,
        results: [
          for (final op in ops)
            SyncOperationResult(
              opUuid: op['op_uuid'] as String,
              type: 'canvass_invoice',
              status: 'failed',
              message: 'Transaksi sudah diputuskan Ditolak (REF-1): Sesi ditutup',
              errorCode: 'queue_decision_final',
              data: {
                'queue_decision': {
                  'action_uuid': 'act-push',
                  'transaction_type': 'canvass_invoice',
                  'transaction_uuid': op['op_uuid'],
                  'decision': 'Ditolak',
                  'decision_reference': 'REF-1',
                  'decision_reason': 'Sesi ditutup',
                  'decided_by': 'manager@example.test',
                },
              },
            ),
        ],
      );
    };

    await syncRepo.pushOutbox();

    expect(calls, hasLength(1));
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(1));
    final entry = entries.single;
    expect(entry.status, 'archived');
    expect(entry.payloadJson, contains('CS-1'));
    expect(entry.lastError, contains('Diarsipkan (Ditolak)'));
    expect(entry.lastError, contains('REF-1'));
    expect(entry.lastError, contains('Sesi ditutup'));
    expect(entry.serverName, 'REF-1');
    expect(await db.activeOutboxCount(testOwner), 0);

    api.lastPushOperations = null;
    final second = await syncRepo.pushOutbox();
    expect(second.entriesProcessed, 0);
    expect(api.lastPushOperations, isNull);
  });
}
