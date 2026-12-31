import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/expense.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/features/expense/expense_repository.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';
import 'support/test_owner.dart';

class _FakeExpenseApi extends SfaApi {
  _FakeExpenseApi()
      : super(
          ApiClient(
            serverUrl: 'https://example.test',
            tokenReader: () async => null,
          ),
        );

  ExpenseOptions? optionsResult;
  ApiException? optionsError;
  ExpenseClaimMutationResult? createResult;
  ApiException? createError;
  Map<String, dynamic>? lastCreatePayload;
  List<ExpenseClaim> listResult = const [];
  ApiException? listError;
  ApiException? pushError;
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  List<Map<String, dynamic>>? lastPushOperations;
  final List<Map<String, dynamic>> logs = [];

  @override
  Future<ExpenseOptions> expenseOptions() async {
    if (optionsError != null) throw optionsError!;
    return optionsResult ??
        const ExpenseOptions(
          expenseTypes: [ExpenseType(name: 'Biaya Lapangan')],
          company: 'Prima Plantation',
          currency: 'IDR',
        );
  }

  @override
  Future<ExpenseClaimMutationResult> createExpenseClaim(
    Map<String, dynamic> payload,
  ) async {
    lastCreatePayload = payload;
    if (createError != null) throw createError!;
    return createResult ??
        ExpenseClaimMutationResult(
          status: 'success',
          claim: ExpenseClaim.fromJson(_claimJson('HR-EXP-1', payload)),
        );
  }

  @override
  Future<List<ExpenseClaim>> listExpenseClaims({int limit = 50}) async {
    if (listError != null) throw listError!;
    return listResult;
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
}

Map<String, dynamic> _claimJson(String name, Map<String, dynamic> payload) => {
      'name': name,
      'uuid': payload['uuid'],
      'employee': 'HR-EMP-1',
      'company': 'Prima Plantation',
      'posting_date': '2026-01-10',
      'currency': 'IDR',
      'total_claimed_amount': payload['amount'],
      'approval_status': 'Draft',
      'status': 'Draft',
      'docstatus': 0,
      'expense_approver': 'manager@example.com',
      'expenses': [
        {
          'expense_date': payload['expense_date'],
          'expense_type': payload['expense_type'],
          'amount': payload['amount'],
          'description': payload['description'],
        },
      ],
    };

void main() {
  test('tanggal biaya hari ini dengan jam tidak dianggap masa depan', () {
    final now = DateTime(2027, 1, 1, 9, 30);
    expect(isExpenseDateInFuture(DateTime(2027, 1, 1, 1, 28), now: now), isFalse);
    expect(expenseDateOnly(DateTime(2027, 1, 1, 1, 28)), DateTime(2027, 1, 1));
    expect(isExpenseDateInFuture(DateTime(2027, 1, 2), now: now), isTrue);
  });

  test('ExpenseOptions dan ExpenseClaim membaca respons API', () {
    final options = ExpenseOptions.fromJson({
      'expense_types': [
        {'name': 'Biaya Lapangan', 'description': 'Biaya operasional'},
      ],
      'company': 'Prima Plantation',
      'currency': 'IDR',
      'posting_date': '2026-01-10',
    });
    expect(options.expenseTypes.single.name, 'Biaya Lapangan');
    expect(options.currency, 'IDR');

    final claim = ExpenseClaim.fromJson(
      _claimJson('HR-EXP-1', {
        'uuid': 'uid-1',
        'amount': 25000,
        'expense_date': '2026-01-10',
        'expense_type': 'Biaya Lapangan',
        'description': 'Bensin',
      }),
    );
    expect(claim.name, 'HR-EXP-1');
    expect(claim.uuid, 'uid-1');
    expect(claim.totalClaimedAmount, 25000);
    expect(claim.approvalStatus, 'Draft');
    expect(claim.isDraft, isTrue);
    expect(claim.expenses.single.expenseType, 'Biaya Lapangan');
  });

  test('submitClaim online sukses tanpa antrean outbox', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeExpenseApi();
    final repo = ExpenseRepository(
      api,
      SyncRepository(api, db, testOwner),
      db,
      testOwner,
    );

    final outcome = await repo.submitClaim(
      uuid: 'uid-online',
      expenseType: 'Biaya Lapangan',
      amount: 25000,
      expenseDate: DateTime(2026, 1, 10),
      description: 'Bensin',
    );

    expect(outcome.isSynced, isTrue);
    expect(outcome.claim?.name, 'HR-EXP-1');
    expect(api.lastCreatePayload?['expense_type'], 'Biaya Lapangan');
    expect(api.lastCreatePayload?['amount'], 25000);
    expect(await db.getOutboxEntries(owner: testOwner), isEmpty);
  });

  test('submitClaim offline masuk outbox dan sinkron ulang tanpa duplikat', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeExpenseApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = ExpenseRepository(api, syncRepo, db, testOwner);
    api.createError = const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    api.pushError = const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );

    final outcome = await repo.submitClaim(
      uuid: 'uid-offline',
      expenseType: 'Biaya Lapangan',
      amount: 15000,
      expenseDate: DateTime(2026, 1, 10),
      description: 'Parkir',
    );
    expect(outcome.isPending, isTrue);

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(1));
    expect(entries.single.opType, 'expense_claim');
    expect(entries.single.status, 'pending');

    final claims = await repo.listClaims();
    expect(claims, hasLength(1));
    expect(claims.single.pendingSync, isTrue);
    expect(claims.single.totalClaimedAmount, 15000);

    // Ulangi uuid sama saat offline tidak menggandakan antrean.
    final again = await repo.submitClaim(
      uuid: 'uid-offline',
      expenseType: 'Biaya Lapangan',
      amount: 15000,
      expenseDate: DateTime(2026, 1, 10),
      description: 'Parkir',
    );
    expect(again.isPending, isTrue);
    expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));

    api.pushError = null;
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          success: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: 'expense_claim',
                status: 'success',
                data: _claimJson(
                  'HR-EXP-2',
                  Map<String, dynamic>.from(op['payload'] as Map),
                ),
              ),
          ],
        );
    final pendingEntries = await db.getOutboxEntries(owner: testOwner);
    await db.updateOutboxEntry(
      pendingEntries.single.opUuid,
      owner: testOwner,
      nextAttemptAt: const Value(null),
    );
    final report = await syncRepo.pushOutbox();
    expect(report.entriesProcessed, 1);
    expect(api.lastPushOperations!.single['type'], 'expense_claim');
    final pushedPayload =
        api.lastPushOperations!.single['payload'] as Map<String, dynamic>;
    expect(pushedPayload['uuid'], 'uid-offline');
    expect(pushedPayload['expense_type'], 'Biaya Lapangan');
    expect(pushedPayload['amount'], 15000);

    final synced = await db.getOutboxEntries(owner: testOwner);
    expect(synced.single.status, 'synced');
    expect(synced.single.serverName, 'HR-EXP-2');
    expect(
      await db.outboxCount(statuses: const ['pending'], owner: testOwner),
      0,
    );
    expect(api.logs.single['status'], 'Success');

    final second = await syncRepo.pushOutbox();
    expect(second.entriesProcessed, 0);
  });

  test('options dan listClaims memakai cache saat offline', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeExpenseApi();
    final repo = ExpenseRepository(
      api,
      SyncRepository(api, db, testOwner),
      db,
      testOwner,
    );
    api.listResult = [
      ExpenseClaim.fromJson(
        _claimJson('HR-EXP-3', {
          'uuid': 'uid-3',
          'amount': 12000,
          'expense_date': '2026-01-10',
          'expense_type': 'Biaya Lapangan',
          'description': 'Air minum',
        }),
      ),
    ];
    final onlineOptions = await repo.options();
    expect(onlineOptions.expenseTypes.single.name, 'Biaya Lapangan');
    final onlineClaims = await repo.listClaims();
    expect(onlineClaims.single.name, 'HR-EXP-3');

    api.optionsError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    api.listError = const ApiException(
      message: 'offline',
      kind: ApiErrorKind.network,
    );
    final cachedOptions = await repo.options();
    expect(cachedOptions.expenseTypes.single.name, 'Biaya Lapangan');
    final cachedClaims = await repo.listClaims();
    expect(cachedClaims.single.name, 'HR-EXP-3');
  });
}
