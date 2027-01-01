import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/config_providers.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/credit.dart';
import 'package:sfa_mobile/core/models/sales_order.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/visit.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/printer/receipt_data.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/orders/order_create_screen.dart';
import 'package:sfa_mobile/features/orders/order_detail_screen.dart';
import 'package:sfa_mobile/features/orders/order_pdf_service.dart';
import 'package:sfa_mobile/features/orders/order_providers.dart';
import 'package:sfa_mobile/features/orders/order_repository.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';
import 'package:sfa_mobile/features/visits/visit_detail_screen.dart';
import 'package:sfa_mobile/features/visits/visit_providers.dart';
import 'package:sfa_mobile/features/visits/visit_repository.dart';

import 'support/test_owner.dart';

class _DummySfaApi extends SfaApi {
  _DummySfaApi()
      : super(
          ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
        );
}

class _NoopSyncController extends SyncController {
  @override
  SyncState build() => const SyncState();

  @override
  Future<void> notifyLocalChange() async {}
}

class _FakeOrderRepository extends OrderRepository {
  _FakeOrderRepository(this.detailResult)
      : super(
          _DummySfaApi(),
          AppDatabase.memory(),
          SyncRepository(_DummySfaApi(), AppDatabase.memory(), testOwner),
          testOwner,
        );

  final OrderDetailOutcome detailResult;
  final List<String> workflowActions = [];
  Map<String, dynamic>? lastUpdatePayload;

  @override
  Future<OrderDetailOutcome> detail(String name) async => detailResult;

  @override
  Future<OrderMutationResult> workflowAction({
    required String name,
    required String action,
  }) async {
    workflowActions.add(action);
    return OrderMutationResult(status: 'success', result: detailResult.result);
  }

  @override
  Future<OrderSaveOutcome> updateDraft(
    Map<String, dynamic> payload, {
    int maxRetries = 5,
    String? deviceId,
    String? appVersion,
  }) async {
    lastUpdatePayload = payload;
    return OrderSaveOutcome(
      status: 'success',
      orderResult: detailResult.result,
    );
  }
}

class _FakeOrderPdfService extends OrderPdfService {
  _FakeOrderPdfService()
      : super(
          _DummySfaApi(),
          ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
        );

  int calls = 0;

  @override
  Future<OrderPdfInfo> shareOrderPdf(String name) async {
    calls += 1;
    return OrderPdfInfo(
      name: name,
      fileName: 'sales-order.pdf',
      fileUrl: '/private/files/sales-order.pdf',
    );
  }
}

OrderDetailOutcome _orderDetail({
  List<Map<String, dynamic>> actions = const [],
  bool editable = true,
  String workflowState = 'Draf',
  int docstatus = 0,
}) {
  final result = OrderResult.fromJson({
    'order': {
      'name': 'SAL-ORD-0001',
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'status': docstatus == 1 ? 'To Deliver and Bill' : 'Draft',
      'workflow_state': workflowState,
      'docstatus': docstatus,
      'currency': 'IDR',
      'total_qty': 2,
      'net_total': 20000,
      'grand_total': 20000,
      'rounded_total': 20000,
      'transaction_date': '2026-12-30',
      'delivery_date': '2027-01-02',
      'sales_person': 'SP-1',
      'items': [
        {
          'item_code': 'A1',
          'item_name': 'Kopi Bubuk',
          'qty': 2,
          'uom': 'Nos',
          'rate': 10000,
          'amount': 20000,
          'is_free_item': 0,
        },
      ],
    },
    'warnings': const [],
    'comments': [
      {
        'name': 'c1',
        'content': 'Catatan salesman',
        'comment_by': 'Sales Satu',
        'creation': '2026-12-30 09:00:00',
      },
    ],
    'actions': actions,
    'editable': editable,
  });
  return OrderDetailOutcome(result: result);
}

Future<void> _pumpWidget(
  WidgetTester tester,
  Widget child, {
  Size size = const Size(320, 640),
  double textScale = 1.5,
  List<Override> overrides = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<bool> _scrollIntoView(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 20; i++) {
    if (finder.evaluate().isNotEmpty) {
      final center = tester.getCenter(finder.first);
      if (center.dy > 60 && center.dy < 580) return true;
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
  }
  return finder.evaluate().isNotEmpty;
}

void main() {
  test('OrderResult memetakan komentar, aksi workflow, dan status editable', () {
    final result = _orderDetail(
      actions: const [
        {'action': 'Ajukan', 'next_state': 'Menunggu Persetujuan', 'allowed': 'Sales User'},
      ],
    ).result;
    expect(result.canEdit, isTrue);
    expect(result.comments.single.content, 'Catatan salesman');
    expect(result.actions.single.action, 'Ajukan');
    expect(result.actions.single.nextState, 'Menunggu Persetujuan');

    final duplicate = _orderDetail(
      actions: const [
        {'action': 'Ajukan', 'next_state': 'Menunggu Persetujuan', 'allowed': 'Sales User'},
        {'action': 'Ajukan', 'next_state': 'Menunggu Persetujuan', 'allowed': 'Canvasser'},
      ],
    ).result;
    expect(duplicate.actions, hasLength(1));
    expect(duplicate.actions.single.allowed, 'Sales User');

    final submitted = _orderDetail(
      editable: false,
      workflowState: 'Disetujui',
      docstatus: 1,
    ).result;
    expect(submitted.canEdit, isFalse);
  });

  test('receipt 58mm bukti pesanan berlabel BUKAN FAKTUR dan ESTIMASI saat offline', () {
    final order = _orderDetail().result.order;
    final data = ReceiptData.fromSalesOrder(order, companyName: 'Prima Plantation');
    final lines = data.previewLines();
    expect(lines.first.trim(), 'BUKTI PESANAN');
    expect(lines.any((line) => line.contains('BUKAN FAKTUR')), isTrue);
    expect(lines.any((line) => line.contains('ESTIMASI')), isFalse);
    expect(lines.any((line) => line.contains('Kopi Bubuk')), isTrue);
    expect(lines.any((line) => line.contains('Total') && line.contains('20,000')), isTrue);
    expect(lines.any((line) => line.contains('Dibayar')), isFalse);
    expect(lines.every((line) => line.length <= 32), isTrue);

    final estimate = ReceiptData.fromSalesOrder(order, isEstimate: true);
    expect(estimate.previewText(), contains('ESTIMASI'));
    expect(estimate.previewLines().first.trim(), 'BUKTI PESANAN');

    final localPending = SalesOrder.fromJson({
      'name': 'local-uuid',
      'customer': 'CUST-1',
      'status': 'Estimasi',
      'workflow_state': 'Offline',
      'docstatus': 0,
      'items': [
        {'item_code': 'A1', 'item_name': 'Kopi Bubuk', 'qty': 2, 'uom': 'Nos'},
      ],
    });
    final pendingData = ReceiptData.fromSalesOrder(localPending, isEstimate: true);
    expect(pendingData.previewText(), contains('Total dihitung saat sinkron'));
  });

  test('SfaApi workflow_action, print_pdf, dan unduh bytes PDF', () async {
    final requests = <RequestOptions>[];
    final adapter = _FakeAdapter((options) async {
      requests.add(options);
      if (options.path.endsWith('order.workflow_action')) {
        return _json({
          'status': 'success',
          'data': {
            'order': {
              'name': 'SAL-ORD-0001',
              'customer': 'CUST-1',
              'docstatus': 0,
              'status': 'Draft',
              'workflow_state': 'Menunggu Persetujuan',
              'grand_total': 20000,
            },
            'actions': [
              {'action': 'Setujui', 'next_state': 'Disetujui', 'allowed': 'Sales Manager'},
            ],
            'editable': false,
          },
        });
      }
      if (options.path.endsWith('order.print_pdf')) {
        return _json({
          'status': 'success',
          'data': {
            'name': 'SAL-ORD-0001',
            'file_name': 'sal-ord-0001.pdf',
            'file_url': '/private/files/sal-ord-0001.pdf',
            'print_format': 'Sales Order Classic',
          },
        });
      }
      if (options.responseType == ResponseType.bytes) {
        return ResponseBody.fromBytes([37, 80, 68, 70], 200);
      }
      return _json({'status': 'success', 'data': {}});
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final client = ApiClient(
      serverUrl: 'https://erp.example.com',
      tokenReader: () async => 'token',
      dio: dio,
    );
    final api = SfaApi(client);

    final action = await api.orderWorkflowAction(
      name: 'SAL-ORD-0001',
      action: 'Ajukan',
    );
    expect(action.isSuccess, isTrue);
    expect(action.result?.order.workflowState, 'Menunggu Persetujuan');
    expect(action.result?.canEdit, isFalse);
    expect(requests.last.uri.path, contains('/api/method/sfa_mobile.api.v1.order.workflow_action'));
    expect(requests.last.data, {'name': 'SAL-ORD-0001', 'action': 'Ajukan'});

    final pdf = await api.orderPrintPdf('SAL-ORD-0001');
    expect(pdf.fileUrl, '/private/files/sal-ord-0001.pdf');
    expect(pdf.printFormat, 'Sales Order Classic');
    expect(requests.last.uri.queryParameters['name'], 'SAL-ORD-0001');

    final bytes = await client.downloadBytes(pdf.fileUrl);
    expect(bytes, [37, 80, 68, 70]);
    expect(requests.last.uri.toString(), contains('/private/files/sal-ord-0001.pdf'));
  });

  testWidgets('OrderDetailScreen 320 dp skala 1.5: aksi workflow, edit, PDF, komentar', (
    tester,
  ) async {
    final detail = _orderDetail(
      actions: const [
        {'action': 'Ajukan', 'next_state': 'Menunggu Persetujuan', 'allowed': 'Sales User'},
      ],
    );
    final repo = _FakeOrderRepository(detail);
    final pdfService = _FakeOrderPdfService();
    await _pumpWidget(
      tester,
      const OrderDetailScreen(name: 'SAL-ORD-0001'),
      overrides: [
        orderDetailProvider.overrideWith((ref, name) async => detail),
        orderRepositoryProvider.overrideWithValue(repo),
        orderPdfServiceProvider.overrideWithValue(pdfService),
      ],
    );

    expect(find.byKey(const Key('orderEditButton')), findsOneWidget);
    expect(find.byKey(const Key('orderReceiptButton')), findsOneWidget);
    expect(find.byKey(const Key('orderSharePdfButton')), findsOneWidget);
    expect(find.byKey(const Key('orderWorkflowButton-Ajukan')), findsOneWidget);

    await _scrollIntoView(tester, find.text('Catatan salesman'));
    expect(find.text('Catatan salesman'), findsOneWidget);

    await _scrollIntoView(tester, find.byKey(const Key('orderSharePdfButton')));
    await tester.tap(find.byKey(const Key('orderSharePdfButton')));
    await tester.pumpAndSettle();
    expect(pdfService.calls, 1);

    await _scrollIntoView(tester, find.byKey(const Key('orderWorkflowButton-Ajukan')));
    await tester.tap(find.byKey(const Key('orderWorkflowButton-Ajukan')));
    await tester.pumpAndSettle();
    expect(find.text('Ajukan Order?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('orderWorkflowConfirmButton')));
    await tester.pumpAndSettle();
    expect(repo.workflowActions, ['Ajukan']);
  });

  testWidgets('OrderDetailScreen menampilkan DPP, PPN, dan Total', (tester) async {
    final detail = _orderDetail();
    await _pumpWidget(
      tester,
      const OrderDetailScreen(name: 'SAL-ORD-0001'),
      overrides: [
        orderDetailProvider.overrideWith((ref, name) async => detail),
        orderRepositoryProvider.overrideWithValue(_FakeOrderRepository(detail)),
      ],
    );
    await _scrollIntoView(tester, find.text('Total'));
    expect(find.text('DPP'), findsOneWidget);
    expect(find.text('PPN'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
  });

  testWidgets('OrderCreateScreen edit draft: tanggal kirim, catatan, dan simpan perubahan', (
    tester,
  ) async {
    final detail = _orderDetail();
    final repo = _FakeOrderRepository(detail);
    await _pumpWidget(
      tester,
      OrderCreateScreen(
        customer: 'CUST-1',
        customerName: 'Toko Makmur',
        editName: 'SAL-ORD-0001',
        initialOrder: detail.result.order,
      ),
      overrides: [
        orderRepositoryProvider.overrideWithValue(repo),
        syncControllerProvider.overrideWith(_NoopSyncController.new),
        creditStatusProvider.overrideWith(
          (ref, customer) async => const CreditStatus(customer: 'CUST-1'),
        ),
        deviceIdProvider.overrideWith((ref) async => 'device-1'),
        sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
      ],
    );

    expect(find.text('Ubah Draft Sales Order'), findsOneWidget);
    expect(find.text('Simpan Perubahan'), findsOneWidget);
    expect(find.byKey(const Key('orderDeliveryDateButton')), findsOneWidget);
    await _scrollIntoView(tester, find.byKey(const Key('orderNoteField')));
    await tester.enterText(
      find.byKey(const Key('orderNoteField')),
      'Konfirmasi via telepon',
    );
    await _scrollIntoView(tester, find.text('Kopi Bubuk'));
    expect(find.text('Kopi Bubuk'), findsOneWidget);
    await tester.tap(find.byKey(const Key('saveOrderDraftButton')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final payload = repo.lastUpdatePayload;
    expect(payload, isNotNull);
    expect(payload!['name'], 'SAL-ORD-0001');
    expect(payload['comment'], 'Konfirmasi via telepon');
    expect(payload['delivery_date'], '2027-01-02');
    expect((payload['items'] as List).single['qty'], 2);
    expect(find.text('Draft Sales Order Tersimpan'), findsOneWidget);
  });

  testWidgets('VisitDetailScreen mengisi nomor SO otomatis dari kunjungan', (
    tester,
  ) async {
    final visit = Visit.fromJson({
      'name': 'SV-0001',
      'uuid': 'visit-uuid-1',
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'status': 'Checked In',
      'sales_order': 'SAL-ORD-0009',
    });
    final db = AppDatabase.memory();
    addTearDown(db.close);
    await _pumpWidget(
      tester,
      const VisitDetailScreen(name: 'SV-0001'),
      overrides: [
        visitDetailProvider.overrideWith((ref, name) async => visit),
        visitRepositoryProvider.overrideWithValue(
          VisitRepository(_DummySfaApi(), db, testOwner),
        ),
        sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
      ],
    );
    await _scrollIntoView(tester, find.byType(TextField));
    await tester.pumpAndSettle();
    final fields = tester.widgetList<TextField>(find.byType(TextField));
    expect(fields.any((field) => field.controller?.text == 'SAL-ORD-0009'), isTrue);
    expect(
      find.text('Terisi otomatis dari order kunjungan.'),
      findsOneWidget,
    );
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
