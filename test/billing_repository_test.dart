import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/billing.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/features/billing/billing_repository.dart';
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

  PaymentMutationResult? createResult;
  ApiException? createError;
  Map<String, dynamic>? lastCreatePayload;
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  ApiException? pushError;
  List<Map<String, dynamic>>? lastPushOperations;
  final List<Map<String, dynamic>> logs = [];
  PaymentDraftListResult? listResult;
  String? lastListStatus;
  PaymentMutationResult? submitResult;
  String? lastSubmitName;
  bool lastOnlyOverdue = false;

  @override
  Future<PaymentMutationResult> createPaymentDraft(Map<String, dynamic> payload) async {
    lastCreatePayload = payload;
    if (createError != null) throw createError!;
    return createResult ?? const PaymentMutationResult(status: 'success');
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
  Future<PaymentDraftListResult> paymentDraftList({String? status, int limit = 50}) async {
    lastListStatus = status;
    return listResult ?? const PaymentDraftListResult();
  }

  @override
  Future<PaymentMutationResult> submitPayment({String? name, String? uuid}) async {
    lastSubmitName = name;
    return submitResult ??
        const PaymentMutationResult(
          status: 'success',
          payment: PaymentEntryDraft(name: 'ACC-PAY-1', customer: 'CUST-1', docstatus: 1),
        );
  }

  @override
  Future<BillingOutstandingResult> billingOutstanding({
    String? fromDate,
    String? toDate,
    String? customer,
    String? salesPerson,
    bool onlyOverdue = false,
    int limit = 100,
  }) async {
    lastOnlyOverdue = onlyOverdue;
    return const BillingOutstandingResult();
  }
}

Map<String, dynamic> _payload(String uuid) => {
      'uuid': uuid,
      'customer': 'CUST-1',
      'sales_invoice': 'ACC-SINV-1',
      'amount': 100000,
      'mode_of_payment': 'Cash',
      'reference_no': 'TRX-1',
    };

Map<String, dynamic> _paymentJson(String name, {String? uuid}) => {
      'name': name,
      'custom_sfa_uuid': uuid ?? 'uid-1',
      'party': 'CUST-1',
      'party_name': 'Toko Makmur',
      'received_amount': 100000,
      'docstatus': 0,
      'references': [
        {
          'reference_doctype': 'Sales Invoice',
          'reference_name': 'ACC-SINV-1',
          'allocated_amount': 100000,
        },
      ],
    };

void main() {
  test('createDraft online sukses tanpa antrean outbox', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    api.createResult = PaymentMutationResult(
      status: 'success',
      payment: PaymentEntryDraft.fromJson(_paymentJson('ACC-PAY-1')),
    );
    final repo = BillingRepository(api, SyncRepository(api, db, testOwner));

    final outcome = await repo.createDraft(_payload('uid-online'));

    expect(outcome.isSynced, isTrue);
    expect(outcome.payment?.name, 'ACC-PAY-1');
    expect(api.lastCreatePayload?['sales_invoice'], 'ACC-SINV-1');
    expect(await db.getOutboxEntries(owner: testOwner), isEmpty);
  });

  test('createDraft offline masuk outbox dan sinkron ulang tanpa duplikat', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = BillingRepository(api, syncRepo);
    api.createError = const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    api.pushError = const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );

    final outcome = await repo.createDraft(_payload('uid-offline'));
    expect(outcome.isPending, isTrue);

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(1));
    expect(entries.single.opType, 'payment_entry_draft');
    expect(entries.single.status, 'pending');

    // Ulangi dengan uuid sama saat offline tidak menggandakan outbox.
    final again = await repo.createDraft(_payload('uid-offline'));
    expect(again.isPending, isTrue);
    expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));

    // Koneksi pulih: push mengirim payload dan menandai synced.
    api.pushError = null;
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          success: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: 'payment_entry_draft',
                status: 'success',
                data: {'payment': _paymentJson('ACC-PAY-2', uuid: 'uid-offline')},
              ),
          ],
        );
    final pendingEntries = await db.getOutboxEntries(owner: testOwner);
    await db.updateOutboxEntry(
      pendingEntries.single.opUuid,
      nextAttemptAt: const Value(null), owner: testOwner, );
    final report = await syncRepo.pushOutbox();
    expect(report.entriesProcessed, 1);
    expect(api.lastPushOperations!.single['type'], 'payment_entry_draft');
    final payload = api.lastPushOperations!.single['payload'] as Map<String, dynamic>;
    expect(payload['uuid'], 'uid-offline');
    expect(payload['sales_invoice'], 'ACC-SINV-1');
    expect(payload['mode_of_payment'], 'Cash');

    final synced = await db.getOutboxEntries(owner: testOwner);
    expect(synced.single.status, 'synced');
    expect(synced.single.serverName, 'ACC-PAY-2');
    expect(await db.outboxCount(statuses: const ['pending'], owner: testOwner, ), 0);
    expect(api.logs.single['status'], 'Success');

    // Push berikutnya tidak mengirim ulang.
    final second = await syncRepo.pushOutbox();
    expect(second.entriesProcessed, 0);
  });

  test('konflik push payment draft dipetakan ke outcome conflict', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = BillingRepository(api, syncRepo);
    api.createError = const ApiException(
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
                type: 'payment_entry_draft',
                status: 'conflict',
                message: 'Payload berbeda',
                data: {'payment': _paymentJson('ACC-PAY-9', uuid: 'uid-conflict')},
              ),
          ],
        );

    final outcome = await repo.createDraft(_payload('uid-conflict'));

    expect(outcome.isConflict, isTrue);
    expect(outcome.payment?.name, 'ACC-PAY-9');
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'conflict');
    expect(entries.single.conflictJson, isNotNull);
  });

  test('submitPayment, daftar draft, dan filter outstanding', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    api.listResult = PaymentDraftListResult(
      payments: [PaymentEntryDraft.fromJson(_paymentJson('ACC-PAY-1'))],
    );
    final repo = BillingRepository(api, SyncRepository(api, db, testOwner));

    final submitted = await repo.submitPayment(name: 'ACC-PAY-1');
    expect(submitted.isSynced, isTrue);
    expect(submitted.payment?.isSubmitted, isTrue);
    expect(api.lastSubmitName, 'ACC-PAY-1');

    final drafts = await repo.paymentDrafts(status: 'draft');
    expect(drafts.single.name, 'ACC-PAY-1');
    expect(api.lastListStatus, 'draft');

    await repo.outstanding(onlyOverdue: true);
    expect(api.lastOnlyOverdue, isTrue);
  });
}
