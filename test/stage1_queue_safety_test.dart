import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/sales_order.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/printer/receipt_data.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/orders/order_providers.dart';
import 'package:sfa_mobile/features/orders/order_repository.dart';
import 'package:sfa_mobile/features/orders/orders_screen.dart';
import 'package:sfa_mobile/features/sync/outbox_policy.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';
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

  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  List<Map<String, dynamic>>? lastPushOperations;
  final List<Map<String, dynamic>> logs = [];

  @override
  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    lastPushOperations = operations;
    return pushHandler?.call(operations) ??
        SyncPushResult(
          total: operations.length,
          success: operations.length,
          results: [
            for (final op in operations)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: op['type'] as String,
                status: 'success',
                data: {
                  'queue_action': {'name': 'QAL-0001'},
                },
              ),
          ],
        );
  }

  @override
  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async {
    logs.add(payload);
    return {'status': 'success', 'data': {}};
  }
}

SyncOutboxEntry _entry({
  required String opUuid,
  required String opType,
  String status = 'failed',
  String? conflictJson,
  String? serverName,
  Map<String, dynamic>? payload,
}) {
  return SyncOutboxEntry(
    ownerServer: testOwner.server,
    ownerUser: testOwner.user,
    opUuid: opUuid,
    opType: opType,
    payloadJson: jsonEncode(
      payload ?? {'uuid': opUuid, 'customer': 'CUST-1', 'amount': 20000},
    ),
    status: status,
    attempts: 1,
    lastError: 'Gagal sementara',
    serverName: serverName,
    conflictJson: conflictJson,
    createdAt: DateTime(2027, 1, 1),
    updatedAt: DateTime(2027, 1, 1),
    nextAttemptAt: null,
    photoBytes: null,
    attachmentName: null,
    uploadedPhotoUrl: null,
  );
}

class _FakeSyncController extends SyncController {
  _FakeSyncController(this.entries);

  final List<SyncOutboxEntry> entries;
  int retryCalls = 0;
  int reviewCalls = 0;
  int discardCalls = 0;
  int resolveCalls = 0;
  String? lastReason;

  @override
  SyncState build() => const SyncState(failedCount: 1);

  @override
  Future<void> retryEntry(String opUuid) async {
    retryCalls++;
  }

  @override
  Future<void> markReview(String opUuid, {String? reason}) async {
    reviewCalls++;
    lastReason = reason;
  }

  @override
  Future<void> discardEntry(String opUuid, {String? reason}) async {
    discardCalls++;
    lastReason = reason;
  }

  @override
  Future<void> resolveConflict(String opUuid, {String? reason}) async {
    resolveCalls++;
    lastReason = reason;
  }
}

Future<void> _pumpOrders(
  WidgetTester tester, {
  required List<SyncOutboxEntry> entries,
  _FakeSyncController? controller,
}) async {
  final fake = controller ?? _FakeSyncController(entries);
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        syncControllerProvider.overrideWith(() => fake),
        syncOutboxProvider.overrideWith((ref) async => entries),
        ordersProvider.overrideWith(
          (ref) async => const OrdersResult(orders: []),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: OrdersScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('antrean pembayaran, nota canvass, retur, absensi, kunjungan tidak bisa dibuang', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final repo = SyncRepository(api, db, testOwner);
    for (final opType in protectedTransactionOpTypes) {
      final uuid = 'protected-$opType';
      await repo.enqueue(
        opType: opType,
        payload: {'uuid': uuid, 'customer': 'CUST-1'},
        opUuid: uuid,
      );
      await expectLater(
        repo.discardEntry(uuid, reason: 'coba buang'),
        throwsA(isA<StateError>()),
        reason: opType,
      );
      final entries = await db.getOutboxEntries(owner: testOwner);
      expect(
        entries.where((e) => e.opUuid == uuid),
        hasLength(1),
        reason: '$opType harus tetap ada',
      );
      expect(
        entries.where((e) => e.opType == queueActionOpType),
        isEmpty,
        reason: '$opType tidak boleh menghasilkan log buang',
      );
    }
  });

  test(
    'draft order hanya bisa dibuang dengan alasan dan log dikirim ke server',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSfaApi();
      final repo = SyncRepository(api, db, testOwner);
      const orderUuid = 'draft-order-1';
      await repo.enqueue(
        opType: 'sales_order',
        opUuid: orderUuid,
        payload: {
          'uuid': orderUuid,
          'customer': 'CUST-1',
          'items': [
            {'item_code': 'A1', 'qty': 2},
          ],
        },
      );

      await expectLater(
        repo.discardEntry(orderUuid),
        throwsA(isA<ArgumentError>()),
      );
      await expectLater(
        repo.discardEntry(orderUuid, reason: '   '),
        throwsA(isA<ArgumentError>()),
      );
      expect(await repo.entryByUuid(orderUuid), isNotNull);

      await repo.discardEntry(orderUuid, reason: 'Salah input outlet');
      expect(await repo.entryByUuid(orderUuid), isNull);
      expect(await db.activeOutboxCount(testOwner), 1);
      final entries = await db.getOutboxEntries(owner: testOwner);
      final logEntry = entries
          .where((e) => e.opType == queueActionOpType)
          .single;
      final logPayload =
          jsonDecode(logEntry.payloadJson) as Map<String, dynamic>;
      expect(logPayload['action'], 'discard');
      expect(logPayload['op_type'], 'sales_order');
      expect(logPayload['op_uuid'], orderUuid);
      expect(logPayload['reason'], 'Salah input outlet');
      expect(logPayload['acted_at'], isNotEmpty);
      expect((logPayload['local_value'] as Map)['customer'], 'CUST-1');

      await repo.pushOutbox();
      final sent = api.lastPushOperations!.single;
      expect(sent['type'], queueActionOpType);
      expect(sent['payload']['action'], 'discard');
      expect(sent['payload']['local_value']['items'][0]['item_code'], 'A1');
      final afterSync = await repo.entryByUuid(logEntry.opUuid);
      expect(afterSync?.status, 'synced');
    },
  );

  test(
    'Gunakan Data Server pada transaksi uang menyimpan salinan lokal ke server',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSfaApi();
      final repo = SyncRepository(api, db, testOwner);
      const paymentUuid = 'pay-money-1';
      await repo.enqueue(
        opType: 'payment_entry_draft',
        opUuid: paymentUuid,
        payload: {
          'uuid': paymentUuid,
          'customer': 'CUST-1',
          'sales_invoice': 'ACC-SINV-1',
          'amount': 20000,
          'mode_of_payment': 'Cash',
        },
      );
      await db.updateOutboxEntry(
        paymentUuid,
        owner: testOwner,
        status: const Value('conflict'),
        serverName: const Value('ACC-PAY-0001'),
        conflictJson: Value(
          jsonEncode({
            'payment': {'name': 'ACC-PAY-0001', 'received_amount': 15000},
            'conflict': true,
          }),
        ),
      );

      await repo.resolveConflictWithServer(
        paymentUuid,
        reason: 'Pakai data server',
      );
      final entries = await db.getOutboxEntries(owner: testOwner);
      final original = entries.firstWhere((e) => e.opUuid == paymentUuid);
      expect(original.status, 'synced');
      expect(original.conflictJson, isNull);
      final logEntry = entries
          .where((e) => e.opType == queueActionOpType)
          .single;
      final logPayload =
          jsonDecode(logEntry.payloadJson) as Map<String, dynamic>;
      expect(logPayload['action'], 'use_server');
      expect(logPayload['op_type'], 'payment_entry_draft');
      expect(logPayload['op_uuid'], paymentUuid);
      expect(logPayload['reason'], 'Pakai data server');
      expect(logPayload['server_reference'], 'ACC-PAY-0001');
      expect((logPayload['local_value'] as Map)['amount'], 20000);
      expect(
        (logPayload['server_value'] as Map)['payment']['name'],
        'ACC-PAY-0001',
      );

      await repo.pushOutbox();
      final sent = api.lastPushOperations!.single;
      expect(sent['type'], queueActionOpType);
      expect(sent['payload']['local_value']['amount'], 20000);
      expect(
        sent['payload']['server_value']['payment']['name'],
        'ACC-PAY-0001',
      );
    },
  );

  test(
    'Perlu Review menahan antrean dan tetap dihitung sebagai antrean aktif',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSfaApi();
      final repo = SyncRepository(api, db, testOwner);
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-1',
        payload: {'uuid': 'visit-1', 'customer': 'CUST-1'},
      );
      await repo.markForReview('visit-1', reason: 'Perlu cek supervisor');
      final entry = await repo.entryByUuid('visit-1');
      expect(entry?.status, 'review');
      expect(entry?.lastError, 'Perlu cek supervisor');
      expect(await db.activeOutboxCount(testOwner), 1);
      expect((await repo.pushOutbox()).entriesProcessed, 0);
    },
  );

  test('nota offline yang dicetak memuat UUID yang bisa dicocokkan', () {
    const uuid = 'uid-off-123';
    final invoice = ReceiptData.fromOfflineOutbox(
      opType: 'canvass_invoice',
      opUuid: uuid,
      payload: {
        'customer': 'CUST-1',
        'session': 'CS-1',
        'client_created_at': '2027-01-01T08:00:00Z',
        'items': [
          {'item_code': 'A1', 'qty': 2, 'uom': 'Nos'},
        ],
      },
    );
    expect(invoice.offlineUuid, uuid);
    expect(invoice.previewText(), contains('UUID: $uuid'));
    expect(invoice.previewText(), contains('ESTIMASI OFFLINE'));
    expect(invoice.previewText(), contains('Total dihitung saat sinkron'));
    expect(invoice.previewText(), contains('A1'));

    final payment = ReceiptData.fromOfflineOutbox(
      opType: 'payment_entry_draft',
      opUuid: uuid,
      payload: {
        'customer': 'CUST-1',
        'amount': 20000,
        'mode_of_payment': 'Cash',
        'sales_invoice': 'ACC-SINV-1',
      },
    );
    expect(payment.previewText(), contains('BUKTI PEMBAYARAN (OFFLINE)'));
    expect(payment.previewText(), contains('UUID: $uuid'));
    expect(payment.previewText(), contains('20,000'));

    final order = ReceiptData.fromSalesOrder(
      SalesOrder(
        name: uuid,
        customer: 'CUST-1',
        status: 'Estimasi',
        workflowState: 'Offline',
        customSfaUuid: uuid,
      ),
      isEstimate: true,
      offlineUuid: uuid,
    );
    expect(order.previewText(), contains('UUID: $uuid'));
    expect(order.previewText(), contains('ESTIMASI'));
  });

  testWidgets(
    'UI antrean lindungi transaksi: hanya Kirim Ulang atau Perlu Review',
    (tester) async {
      for (final opType in protectedTransactionOpTypes) {
        final uuid = 'ui-$opType';
        final entry = _entry(opUuid: uuid, opType: opType);
        final controller = _FakeSyncController([entry]);
        await _pumpOrders(tester, entries: [entry], controller: controller);
        expect(
          find.byKey(Key('discard-$uuid')),
          findsNothing,
          reason: '$opType tidak boleh punya tombol Buang',
        );
        await tester.scrollUntilVisible(
          find.byKey(Key('markReview-$uuid')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(Key('retry-$uuid')), findsOneWidget);
        expect(find.byKey(Key('markReview-$uuid')), findsOneWidget);
        expect(find.text('Buang'), findsNothing);
      }
    },
  );

  testWidgets('UI draft order Buang wajib alasan', (tester) async {
    final entry = _entry(opUuid: 'order-ui-1', opType: 'sales_order');
    final controller = _FakeSyncController([entry]);
    await _pumpOrders(tester, entries: [entry], controller: controller);
    await tester.tap(find.byKey(const Key('discard-order-ui-1')));
    await tester.pumpAndSettle();
    expect(find.text('Buang draft order?'), findsOneWidget);
    final confirm = find.byKey(const Key('confirmDiscardButton'));
    expect(tester.widget<FilledButton>(confirm).onPressed, isNull);
    await tester.enterText(
      find.byKey(const Key('discardReasonField')),
      'Salah pilih outlet',
    );
    await tester.pump();
    expect(tester.widget<FilledButton>(confirm).onPressed, isNotNull);
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(controller.discardCalls, 1);
    expect(controller.lastReason, 'Salah pilih outlet');
  });
}
