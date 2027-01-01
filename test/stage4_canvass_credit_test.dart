import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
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

  bool failCreateNetwork = false;
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  List<Map<String, dynamic>>? lastPushOperations;

  @override
  Future<CanvassInvoiceMutationResult> canvassCreateInvoice(
    Map<String, dynamic> payload,
  ) async {
    if (failCreateNetwork) {
      throw const ApiException(
        message: 'Tidak dapat terhubung ke server.',
        kind: ApiErrorKind.network,
      );
    }
    return const CanvassInvoiceMutationResult(status: 'success');
  }

  @override
  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    lastPushOperations = operations;
    return pushHandler?.call(operations) ??
        const SyncPushResult(total: 0, results: []);
  }

  @override
  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async => {
    'status': 'success',
    'data': {},
  };
}

void main() {
  test('CanvassInvoice memetakan tipe pembayaran, jatuh tempo, dan flag', () {
    final invoice = CanvassInvoice.fromJson({
      'name': 'ACC-SINV-CR-1',
      'customer': 'CUST-1',
      'customer_name': 'Toko Kredit',
      'docstatus': 1,
      'posting_date': '2027-01-01',
      'due_date': '2027-01-31',
      'custom_sfa_canvass_payment_type': 'Credit',
      'custom_sfa_credit_flag': 1,
      'custom_sfa_split_invoice_flag': 1,
      'custom_sfa_split_invoice_total': 60000,
      'custom_sfa_split_invoice_count': 3,
      'custom_sfa_requires_escalation': 1,
      'custom_sfa_escalation_reason': 'credit_limit_exceeded, split_invoice',
      'grand_total': 20000,
      'outstanding_amount': 20000,
      'items': [],
    });
    expect(invoice.paymentType, 'Credit');
    expect(invoice.dueDate, DateTime(2027, 1, 31));
    expect(invoice.creditFlag, isTrue);
    expect(invoice.splitInvoiceFlag, isTrue);
    expect(invoice.splitInvoiceTotal, 60000);
    expect(invoice.splitInvoiceCount, 3);
    expect(invoice.requiresEscalation, isTrue);
    expect(invoice.escalationReason, contains('split_invoice'));
  });

  test(
    'nota canvass gagal sinkron ditandai Perlu Review tanpa dihapus',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSfaApi();
      final repo = SyncRepository(api, db, testOwner);
      await repo.enqueue(
        opType: 'canvass_invoice',
        opUuid: 'cv-inv-review',
        payload: {
          'uuid': 'cv-inv-review',
          'customer': 'CUST-1',
          'session': 'CS-1',
          'payment_type': 'Credit',
          'items': [
            {'item_code': 'A1', 'qty': 2, 'uom': 'Nos'},
          ],
        },
      );
      await repo.enqueue(
        opType: 'canvass_return',
        opUuid: 'cv-ret-review',
        payload: {
          'uuid': 'cv-ret-review',
          'return_against': 'ACC-SINV-1',
          'session': 'CS-1',
          'items': [
            {'item_code': 'A1', 'qty': 1, 'uom': 'Nos'},
          ],
        },
      );
      api.pushHandler = (ops) => SyncPushResult(
        total: ops.length,
        failed: ops.length,
        results: [
          for (final op in ops)
            SyncOperationResult(
              opUuid: op['op_uuid'] as String,
              type: op['type'] as String,
              status: 'failed',
              message: 'Limit piutang canvass CUST-1 terlampaui.',
              errorCode: 'canvass_credit_blocked',
            ),
        ],
      );

      final report = await repo.pushOutbox();
      expect(report.entriesProcessed, 2);
      final entries = await db.getOutboxEntries(owner: testOwner);
      expect(entries.length, 2);
      for (final entry in entries) {
        expect(entry.status, 'review');
        expect(entry.lastError, contains('Limit piutang canvass'));
        expect(entry.nextAttemptAt, isNull);
      }
      final invoiceEntry = entries.singleWhere(
        (e) => e.opType == 'canvass_invoice',
      );
      final payload = jsonDecode(invoiceEntry.payloadJson) as Map;
      expect(payload['payment_type'], 'Credit');
      expect(payload['items'], isNotEmpty);
      expect(await db.activeOutboxCount(testOwner), 2);
      expect((await repo.pushOutbox()).entriesProcessed, 0);
    },
  );

  test('repository offline memetakan nota ditolak ke status review', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi()..failCreateNetwork = true;
    api.pushHandler = (ops) => SyncPushResult(
      total: ops.length,
      failed: ops.length,
      results: [
        for (final op in ops)
          SyncOperationResult(
            opUuid: op['op_uuid'] as String,
            type: 'canvass_invoice',
            status: 'failed',
            message: 'Customer memiliki 1 invoice overdue dengan total 50000.',
            errorCode: 'canvass_credit_blocked',
          ),
      ],
    );
    final repo = CanvassRepository(api, SyncRepository(api, db, testOwner));
    final outcome = await repo.createInvoice({
      'uuid': 'cv-off-review',
      'customer': 'CUST-1',
      'session': 'CS-1',
      'payment_type': 'Cash',
      'items': [
        {'item_code': 'A1', 'qty': 1, 'uom': 'Nos'},
      ],
    });
    expect(outcome.isReview, isTrue);
    expect(outcome.message, contains('overdue'));
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'review');
    expect(entries.single.opType, 'canvass_invoice');
    final payload = jsonDecode(entries.single.payloadJson) as Map;
    expect(payload['payment_type'], 'Cash');
    expect(payload['customer'], 'CUST-1');
  });
}
