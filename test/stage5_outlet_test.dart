import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/credit.dart';
import 'package:sfa_mobile/core/models/outlet.dart';
import 'package:sfa_mobile/core/models/outlet_history.dart';
import 'package:sfa_mobile/core/models/stock.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/orders/order_providers.dart';
import 'package:sfa_mobile/features/outlets/outlet_detail_screen.dart';
import 'package:sfa_mobile/features/outlets/outlet_providers.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';

import 'support/test_owner.dart';

class _PullApi extends SfaApi {
  _PullApi()
      : super(
          ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
        );

  SyncPullData pullData = const SyncPullData();

  @override
  Future<SyncPullData> syncPull({
    String? customerCursor,
    String? itemCursor,
    bool? includeExtras,
  }) async => pullData;
}

Future<void> _pumpAt(
  WidgetTester tester,
  Widget child, {
  required List<Override> overrides,
}) async {
  await tester.binding.setSurfaceSize(const Size(320, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: child!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 25; i++) {
    if (finder.evaluate().isNotEmpty) {
      final center = tester.getCenter(finder.first);
      if (center.dy > 60 && center.dy < 580) return;
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
  }
}

OutletDetail _detail() => const OutletDetail(
      outlet: Outlet(
        name: 'CUST-1',
        customerName: 'Toko Makmur Sejahtera Abadi',
        territory: 'Sulawesi Selatan',
        city: 'Makassar',
        latitude: -5.14,
        longitude: 119.43,
      ),
    );

void main() {
  test('OutletHistory dan SyncPullData.inactiveItemCodes diparsing', () {
    final history = OutletHistory.fromJson({
      'customer': 'CUST-1',
      'orders': [
        {
          'name': 'SAL-ORD-2026-00001',
          'transaction_date': '2026-12-30',
          'status': 'Draft',
          'workflow_state': 'Draf',
          'docstatus': 0,
          'currency': 'IDR',
          'grand_total': 20000,
          'rounded_total': 20000,
        },
      ],
      'invoices': [
        {
          'name': 'ACC-SINV-2026-00001',
          'posting_date': '2026-12-20',
          'due_date': '2026-12-25',
          'status': 'Unpaid',
          'docstatus': 1,
          'currency': 'IDR',
          'grand_total': 50000,
          'outstanding_amount': 30000,
        },
      ],
      'counts': {'orders': 1, 'invoices': 1},
    });
    expect(history.orders.single.name, 'SAL-ORD-2026-00001');
    expect(history.orders.single.isDraft, isTrue);
    expect(history.orders.single.displayTotal, 20000);
    final invoice = history.invoices.single;
    expect(invoice.name, 'ACC-SINV-2026-00001');
    expect(invoice.outstandingAmount, 30000);
    expect(invoice.isUnpaid, isTrue);
    expect(invoice.isPaid, isFalse);

    final pull = SyncPullData.fromJson({
      'items': [
        {
          'item_code': 'A1',
          'item_name': 'Kopi Aktif',
          'is_stock_item': 1,
          'is_sales_item': 1,
          'disabled': 0,
          'barcodes': const [],
          'uoms': const [],
        },
      ],
      'inactive_item_codes': ['B2', 'C3'],
    });
    expect(pull.items.single.itemCode, 'A1');
    expect(pull.inactiveItemCodes, ['B2', 'C3']);
  });

  test('SfaApi outletHistory memanggil endpoint dan query limit', () async {
    final requests = <RequestOptions>[];
    final adapter = _FakeAdapter((options) async {
      requests.add(options);
      if (options.path.endsWith('outlet.history')) {
        return _json({
          'status': 'success',
          'data': {
            'customer': 'CUST-1',
            'orders': [
              {
                'name': 'SAL-ORD-1',
                'transaction_date': '2026-12-30',
                'status': 'Draft',
                'docstatus': 0,
                'grand_total': 10000,
              },
            ],
            'invoices': const [],
          },
        });
      }
      return _json({'status': 'success', 'data': {}});
    });
    final api = SfaApi(
      ApiClient(
        serverUrl: 'https://erp.example.com',
        tokenReader: () async => 'token',
        dio: Dio()..httpClientAdapter = adapter,
      ),
    );
    final history = await api.outletHistory('CUST-1', limit: 10);
    expect(history.orders.single.name, 'SAL-ORD-1');
    expect(requests.single.uri.path, contains('/api/method/sfa_mobile.api.v1.outlet.history'));
    expect(requests.single.uri.queryParameters['customer'], 'CUST-1');
    expect(requests.single.uri.queryParameters['limit'], '10');
  });

  test('pull menghapus item nonaktif dari cache katalog, offer, dan menandai order review', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _PullApi();
    await db.cacheCatalogItems(
      const [
        CatalogItem(itemCode: 'A1', itemName: 'Kopi Aktif'),
        CatalogItem(itemCode: 'B2', itemName: 'Teh Nonaktif'),
        CatalogItem(itemCode: 'C3', itemName: 'Gula Non-Sales'),
      ],
      owner: testOwner,
    );
    await db.cacheStockOffers(
      'CUST-1',
      const [
        StockItem(itemCode: 'B2', itemName: 'Teh Nonaktif'),
        StockItem(itemCode: 'C3', itemName: 'Gula Non-Sales'),
      ],
      owner: testOwner,
    );
    final syncRepo = SyncRepository(api, db, testOwner);
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-b2',
      payload: {
        'uuid': 'order-b2',
        'customer': 'CUST-1',
        'items': [
          {'item_code': 'B2', 'qty': 1, 'uom': 'Nos'},
        ],
      },
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-a1',
      payload: {
        'uuid': 'order-a1',
        'customer': 'CUST-1',
        'items': [
          {'item_code': 'A1', 'qty': 1, 'uom': 'Nos'},
        ],
      },
    );

    api.pullData = const SyncPullData(
      items: [
        CatalogItem(itemCode: 'A1', itemName: 'Kopi Aktif'),
        CatalogItem(itemCode: 'B2', itemName: 'Teh Nonaktif', disabled: true),
      ],
      inactiveItemCodes: ['C3'],
    );
    await syncRepo.pullMasters();

    final catalog = await db.getCachedCatalogItems(owner: testOwner);
    expect(catalog.map((e) => e.itemCode), ['A1']);
    final offers = await db.getCachedStockOffers(
      owner: testOwner,
      customer: 'CUST-1',
    );
    expect(offers, isEmpty);

    final entries = await db.getOutboxEntries(owner: testOwner);
    final blocked = entries.firstWhere((e) => e.opUuid == 'order-b2');
    expect(blocked.status, 'review');
    expect(blocked.lastError, contains('B2'));
    final active = entries.firstWhere((e) => e.opUuid == 'order-a1');
    expect(active.status, 'pending');
  });

  test('cacheCatalogItems tidak menyimpan item nonaktif', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    await db.cacheCatalogItems(
      const [
        CatalogItem(itemCode: 'A1', itemName: 'Kopi Aktif'),
        CatalogItem(itemCode: 'B2', itemName: 'Teh Nonaktif', disabled: true),
      ],
      owner: testOwner,
    );
    final catalog = await db.getCachedCatalogItems(owner: testOwner);
    expect(catalog.map((e) => e.itemCode), ['A1']);

    await db.cacheCatalogItems(
      const [CatalogItem(itemCode: 'A1', itemName: 'Kopi Nonaktif', disabled: true)],
      owner: testOwner,
    );
    expect(await db.getCachedCatalogItems(owner: testOwner), isEmpty);
  });

  testWidgets('OutletDetailScreen 320 dp skala 1.5: riwayat order dan faktur outlet', (
    tester,
  ) async {
    final history = OutletHistory.fromJson({
      'customer': 'CUST-1',
      'orders': [
        {
          'name': 'SAL-ORD-2026-00001',
          'transaction_date': '2026-12-30',
          'status': 'Draft',
          'workflow_state': 'Draf',
          'docstatus': 0,
          'currency': 'IDR',
          'grand_total': 20000,
          'rounded_total': 20000,
        },
      ],
      'invoices': [
        {
          'name': 'ACC-SINV-2026-00001',
          'posting_date': '2026-12-20',
          'due_date': '2026-12-25',
          'status': 'Unpaid',
          'docstatus': 1,
          'currency': 'IDR',
          'grand_total': 50000,
          'outstanding_amount': 30000,
        },
        {
          'name': 'ACC-SINV-2026-00002',
          'posting_date': '2026-12-21',
          'due_date': '2026-12-28',
          'status': 'Paid',
          'docstatus': 1,
          'currency': 'IDR',
          'grand_total': 10000,
          'outstanding_amount': 0,
        },
      ],
    });
    await _pumpAt(
      tester,
      const OutletDetailScreen(customer: 'CUST-1'),
      overrides: [
        outletDetailProvider.overrideWith((ref, customer) async => _detail()),
        outletHistoryProvider.overrideWith((ref, customer) async => history),
        creditStatusProvider.overrideWith(
          (ref, customer) async => const CreditStatus(customer: 'CUST-1'),
        ),
      ],
    );
    await _scrollTo(tester, find.text('Riwayat Order (1)'));
    expect(find.text('Riwayat Order (1)'), findsOneWidget);
    await _scrollTo(tester, find.text('SAL-ORD-2026-00001'));
    expect(find.text('SAL-ORD-2026-00001'), findsOneWidget);
    expect(find.text('Draft'), findsOneWidget);

    await _scrollTo(tester, find.text('Riwayat Faktur (2)'));
    expect(find.text('Riwayat Faktur (2)'), findsOneWidget);
    await _scrollTo(tester, find.text('ACC-SINV-2026-00001'));
    expect(find.text('ACC-SINV-2026-00001'), findsOneWidget);
    expect(find.text('Jatuh tempo'), findsOneWidget);
    expect(find.textContaining('Sisa'), findsOneWidget);

    await _scrollTo(tester, find.text('ACC-SINV-2026-00002'));
    expect(find.text('Lunas'), findsOneWidget);
  });

  testWidgets('OutletDetailScreen riwayat kosong menampilkan keadaan kosong', (
    tester,
  ) async {
    await _pumpAt(
      tester,
      const OutletDetailScreen(customer: 'CUST-1'),
      overrides: [
        outletDetailProvider.overrideWith((ref, customer) async => _detail()),
        outletHistoryProvider.overrideWith(
          (ref, customer) async => const OutletHistory(customer: 'CUST-1'),
        ),
        creditStatusProvider.overrideWith(
          (ref, customer) async => const CreditStatus(customer: 'CUST-1'),
        ),
      ],
    );
    await _scrollTo(tester, find.text('Belum ada order untuk outlet ini.'));
    expect(find.text('Belum ada order untuk outlet ini.'), findsOneWidget);
    await _scrollTo(tester, find.text('Belum ada faktur untuk outlet ini.'));
    expect(find.text('Belum ada faktur untuk outlet ini.'), findsOneWidget);
  });
}

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);
  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(Map<String, dynamic> body) => ResponseBody.fromString(
      jsonEncode(body),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
