import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/billing.dart';
import 'package:sfa_mobile/core/models/canvass.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/features/canvass/canvass_repository.dart';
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

  CanvassInvoiceMutationResult? invoiceResult;
  CanvassInvoiceMutationResult? returnResult;
  ApiException? invoiceError;
  CanvassPaymentMutationResult? paymentResult;
  ApiException? paymentError;
  CanvassStockMutationResult? stockResult;
  Map<String, dynamic>? lastPayload;
  List<Map<String, dynamic>>? lastPushOperations;
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  ApiException? pushError;
  final List<Map<String, dynamic>> logs = [];
  CanvassSessionMutationResult? sessionResult;
  CanvassInvoice? detailResult;

  @override
  Future<CanvassInvoiceMutationResult> canvassCreateInvoice(Map<String, dynamic> payload) async {
    lastPayload = payload;
    if (invoiceError != null) throw invoiceError!;
    return invoiceResult ??
        CanvassInvoiceMutationResult(
          status: 'success',
          invoice: _invoice('ACC-SINV-1'),
        );
  }

  @override
  Future<CanvassInvoiceMutationResult> canvassCreateReturn(Map<String, dynamic> payload) async {
    lastPayload = payload;
    if (invoiceError != null) throw invoiceError!;
    return returnResult ??
        CanvassInvoiceMutationResult(
          status: 'success',
          invoice: _invoice('ACC-SINV-R', isReturn: true),
        );
  }

  @override
  Future<CanvassPaymentMutationResult> canvassCreatePayment(Map<String, dynamic> payload) async {
    lastPayload = payload;
    if (paymentError != null) throw paymentError!;
    return paymentResult ??
        const CanvassPaymentMutationResult(
          status: 'success',
          payment: PaymentEntryDraft(name: 'ACC-PAY-1', customer: 'CUST-1'),
        );
  }

  @override
  Future<CanvassStockMutationResult> canvassStockLoad(Map<String, dynamic> payload) async {
    lastPayload = payload;
    return stockResult ??
        CanvassStockMutationResult(
          status: 'success',
          stockEntry: const CanvassStockEntry(name: 'MAT-STE-1', purpose: 'Load', docstatus: 1),
          session: CanvassSession.fromJson(_sessionJson()),
        );
  }

  @override
  Future<CanvassStockMutationResult> canvassStockReturn(Map<String, dynamic> payload) async {
    lastPayload = payload;
    return stockResult ??
        CanvassStockMutationResult(
          status: 'success',
          stockEntry: const CanvassStockEntry(name: 'MAT-STE-2', purpose: 'Return', docstatus: 1),
          session: CanvassSession.fromJson(_sessionJson(status: 'Closed')),
        );
  }

  @override
  Future<CanvassSessionMutationResult> canvassSessionOpen(Map<String, dynamic> payload) async {
    lastPayload = payload;
    return sessionResult ??
        CanvassSessionMutationResult(
          status: 'success',
          session: CanvassSession.fromJson(_sessionJson()),
        );
  }

  @override
  Future<CanvassSessionMutationResult> canvassCloseSession({
    required String name,
    required double depositedAmount,
    List<Map<String, dynamic>> deposits = const [],
    String? notes,
  }) async {
    return CanvassSessionMutationResult(
      status: 'success',
      session: CanvassSession.fromJson(_sessionJson(status: 'Closed')),
    );
  }

  @override
  Future<CanvassInvoice> canvassInvoiceDetail(String name) async =>
      detailResult ?? _invoice(name);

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
}

CanvassInvoice _invoice(String name, {bool isReturn = false}) => CanvassInvoice.fromJson({
      'name': name,
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'docstatus': 1,
      'is_return': isReturn ? 1 : 0,
      'grand_total': isReturn ? -10000 : 20000,
      'outstanding_amount': isReturn ? 0 : 20000,
      'currency': 'IDR',
      'items': [
        {'item_code': 'ITEM-1', 'item_name': 'Kopi', 'qty': 2, 'uom': 'Nos', 'rate': 10000},
      ],
    });

Map<String, dynamic> _sessionJson({String status = 'Open'}) => {
      'name': 'CS-2026-00001',
      'uuid': 'uid-session',
      'status': status,
      'vehicle_warehouse': 'WH-Vehicle',
      'opening_cash': 50000,
      'cash_expected': 70000,
      'invoices': [
        {'name': 'ACC-SINV-1', 'customer': 'CUST-1', 'grand_total': 20000, 'outstanding_amount': 20000},
      ],
    };

void main() {
  test('createInvoice online sukses tanpa outbox', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final repo = CanvassRepository(api, SyncRepository(api, db, testOwner));

    final result = await repo.createInvoice({
      'uuid': 'uid-inv-online',
      'customer': 'CUST-1',
      'session': 'CS-1',
      'items': [
        {'item_code': 'ITEM-1', 'qty': 2, 'uom': 'Nos'},
      ],
    });

    expect(result.isSuccess, isTrue);
    expect(result.invoice?.name, 'ACC-SINV-1');
    expect(api.lastPayload?['session'], 'CS-1');
    expect(await db.getOutboxEntries(owner: testOwner), isEmpty);
  });

  test('createInvoice offline masuk outbox dan sinkron ulang tanpa duplikat', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = CanvassRepository(api, syncRepo);
    api.invoiceError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    api.pushError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );

    final pending = await repo.createInvoice({
      'uuid': 'uid-inv-offline',
      'customer': 'CUST-1',
      'session': 'CS-1',
      'items': [
        {'item_code': 'ITEM-1', 'qty': 2, 'uom': 'Nos'},
      ],
    });
    expect(pending.status, 'pending');
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.opType, 'canvass_invoice');
    expect(entries.single.status, 'pending');

    final again = await repo.createInvoice({
      'uuid': 'uid-inv-offline',
      'customer': 'CUST-1',
      'session': 'CS-1',
      'items': [
        {'item_code': 'ITEM-1', 'qty': 2, 'uom': 'Nos'},
      ],
    });
    expect(again.status, 'pending');
    expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));

    api.pushError = null;
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          success: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: 'canvass_invoice',
                status: 'success',
                data: {
                  'invoice': {
                    'name': 'ACC-SINV-9',
                    'customer': 'CUST-1',
                    'docstatus': 1,
                    'grand_total': 20000,
                    'items': [],
                  },
                },
              ),
          ],
        );
    await db.updateOutboxEntry(
      entries.single.opUuid,
      nextAttemptAt: const Value(null), owner: testOwner, );
    final report = await syncRepo.pushOutbox();
    expect(report.entriesProcessed, 1);
    expect(api.lastPushOperations!.single['type'], 'canvass_invoice');
    final payload = api.lastPushOperations!.single['payload'] as Map<String, dynamic>;
    expect(payload['uuid'], 'uid-inv-offline');
    expect(payload['session'], 'CS-1');
    final synced = await db.getOutboxEntries(owner: testOwner);
    expect(synced.single.status, 'synced');
    expect(synced.single.serverName, 'ACC-SINV-9');
  });

  test('createReturn dan createPayment offline/konflik', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = CanvassRepository(api, syncRepo);

    final returnResult = await repo.createReturn({
      'uuid': 'uid-ret',
      'return_against': 'ACC-SINV-1',
      'items': [
        {'item_code': 'ITEM-1', 'qty': 1, 'uom': 'Nos'},
      ],
      'session': 'CS-1',
    });
    expect(returnResult.isSuccess, isTrue);
    expect(returnResult.invoice?.isReturn, isTrue);

    final payment = await repo.createPayment({
      'uuid': 'uid-pay',
      'sales_invoice': 'ACC-SINV-1',
      'amount': 20000,
      'mode_of_payment': 'Cash',
    });
    expect(payment.isSuccess, isTrue);
    expect(payment.payment?.name, 'ACC-PAY-1');

    api.paymentError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          conflict: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: 'canvass_payment',
                status: 'conflict',
                message: 'Payload berbeda',
                data: {
                  'payment': {'name': 'ACC-PAY-9', 'party': 'CUST-1'},
                },
              ),
          ],
        );
    final conflict = await repo.createPayment({
      'uuid': 'uid-pay-conflict',
      'sales_invoice': 'ACC-SINV-1',
      'amount': 10000,
      'mode_of_payment': 'Cash',
    });
    expect(conflict.isConflict, isTrue);
    expect(conflict.payment?.name, 'ACC-PAY-9');
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.where((e) => e.opType == 'canvass_payment').single.status, 'conflict');
  });

  test('operasi sesi dan stok canvass memanggil API', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final repo = CanvassRepository(api, SyncRepository(api, db, testOwner));

    final opened = await repo.openSession({
      'uuid': 'uid-session',
      'vehicle_warehouse': 'WH-Vehicle',
      'opening_cash': 50000,
    });
    expect(opened.isSuccess, isTrue);
    expect(opened.session?.vehicleWarehouse, 'WH-Vehicle');

    final closed = await repo.closeSession(
      name: 'CS-2026-00001',
      depositedAmount: 70000,
      deposits: [
        CanvassDeposit(
          depositDate: DateTime(2026, 12, 29),
          modeOfPayment: 'Cash',
          amount: 70000,
          referenceNo: 'DEP-1',
        ),
      ],
    );
    expect(closed.isSuccess, isTrue);
    expect(closed.session?.isClosed, isTrue);

    final loaded = await repo.stockLoad({
      'uuid': 'uid-load',
      'session': 'CS-2026-00001',
      'from_warehouse': 'WH-Main',
      'items': [
        {'item_code': 'ITEM-1', 'qty': 5, 'uom': 'Nos'},
      ],
    });
    expect(loaded.stockEntry?.name, 'MAT-STE-1');
    final returned = await repo.stockReturn({
      'uuid': 'uid-return',
      'session': 'CS-2026-00001',
      'to_warehouse': 'WH-Main',
      'items': [
        {'item_code': 'ITEM-1', 'qty': 5, 'uom': 'Nos'},
      ],
    });
    expect(returned.stockEntry?.purpose, 'Return');

    final detail = await repo.invoiceDetail('ACC-SINV-1');
    expect(detail.items.single.itemCode, 'ITEM-1');
  });
}
