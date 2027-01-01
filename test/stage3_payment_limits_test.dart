import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/billing.dart';
import 'package:sfa_mobile/core/models/canvass.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/billing/billing_providers.dart';
import 'package:sfa_mobile/features/billing/billing_repository.dart';
import 'package:sfa_mobile/features/billing/payment_draft_screen.dart';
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
  bool failCreateDraftNetwork = false;

  @override
  Future<PaymentMutationResult> createPaymentDraft(
    Map<String, dynamic> payload,
  ) async {
    if (failCreateDraftNetwork) {
      throw const ApiException(
        message: 'Tidak dapat terhubung ke server.',
        kind: ApiErrorKind.network,
      );
    }
    return const PaymentMutationResult(status: 'success');
  }

  @override
  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    return pushHandler?.call(operations) ??
        const SyncPushResult(total: 0, success: 0, results: []);
  }

  @override
  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async {
    return {'status': 'success', 'data': {}};
  }
}

void main() {
  test(
    'model invoice memetakan pending confirmation dan sisa dapat dibayar',
    () {
      final invoice = OutstandingInvoice.fromJson({
        'name': 'ACC-SINV-1',
        'customer': 'CUST-1',
        'outstanding_amount': 100000,
        'pending_confirmation_amount': 40000,
        'available_amount': 60000,
        'due_date': '2027-01-10',
      });
      expect(invoice.outstandingAmount, 100000);
      expect(invoice.pendingConfirmationAmount, 40000);
      expect(invoice.availableAmount, 60000);
      expect(invoice.availableToPay, 60000);

      final fallback = OutstandingInvoice.fromJson({
        'name': 'ACC-SINV-2',
        'customer': 'CUST-1',
        'outstanding_amount': 100000,
        'pending_confirmation_amount': 30000,
      });
      expect(fallback.availableToPay, 70000);

      final canvass = CanvassInvoice.fromJson({
        'name': 'ACC-SINV-3',
        'customer': 'CUST-1',
        'outstanding_amount': 20000,
        'pending_confirmation_amount': 5000,
        'available_amount': 15000,
      });
      expect(canvass.pendingConfirmationAmount, 5000);
      expect(canvass.availableToPay, 15000);
    },
  );

  test(
    'sync push payment melebihi sisa ditandai Perlu Review dan tidak dihapus',
    () async {
      for (final opType in const ['payment_entry_draft', 'canvass_payment']) {
        final db = AppDatabase.memory();
        addTearDown(db.close);
        final api = _FakeSfaApi();
        final repo = SyncRepository(api, db, testOwner);
        final uuid = 'review-$opType';
        final payload = {
          'uuid': uuid,
          'customer': 'CUST-1',
          'sales_invoice': 'ACC-SINV-1',
          'amount': 80000,
          'mode_of_payment': 'Cash',
        };
        await repo.enqueue(opType: opType, opUuid: uuid, payload: payload);
        api.pushHandler = (ops) => SyncPushResult(
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: op['type'] as String,
                status: 'failed',
                message: 'Jumlah pembayaran melebihi sisa yang dapat dibayar. Outstanding 100000, menunggu konfirmasi 40000, sisa 60000.',
                errorCode: 'payment_exceeds_available',
              ),
          ],
          total: ops.length,
          failed: ops.length,
        );
        final report = await repo.pushOutbox();
        expect(report.entriesProcessed, 1);
        final entry = await repo.entryByUuid(uuid);
        expect(entry, isNotNull);
        expect(entry!.status, 'review');
        expect(entry.lastError, contains('sisa 60000'));
        expect(entry.nextAttemptAt, isNull);
        expect(
          Map<String, dynamic>.from(
            jsonDecode(entry.payloadJson) as Map,
          )['amount'],
          80000,
        );
        expect(await db.outboxCount(owner: testOwner), 1);
        final second = await repo.pushOutbox();
        expect(second.entriesProcessed, 0);
      }
    },
  );

  test(
    'BillingRepository memetakan payment exceeds available ke status review',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSfaApi()..failCreateDraftNetwork = true;
      api.pushHandler = (ops) => SyncPushResult(
        results: [
          for (final op in ops)
            SyncOperationResult(
              opUuid: op['op_uuid'] as String,
              type: 'payment_entry_draft',
              status: 'failed',
              message: 'Jumlah pembayaran melebihi sisa yang dapat dibayar.',
              errorCode: 'payment_exceeds_available',
            ),
        ],
        total: ops.length,
        failed: ops.length,
      );
      final repo = BillingRepository(api, SyncRepository(api, db, testOwner));
      final outcome = await repo.createDraft({
        'uuid': 'uid-review',
        'customer': 'CUST-1',
        'sales_invoice': 'ACC-SINV-1',
        'amount': 80000,
        'mode_of_payment': 'Cash',
      });
      expect(outcome.isReview, isTrue);
      expect(outcome.message, contains('melebihi sisa'));
      final entry = await db.getOutboxEntries(owner: testOwner);
      expect(entry.single.status, 'review');
      expect(await db.outboxCount(owner: testOwner), 1);
    },
  );

  testWidgets('PaymentDraftScreen menampilkan menunggu konfirmasi dan sisa', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          paymentModesProvider.overrideWith(
            (ref) async => const [
              PaymentMode(
                modeOfPayment: 'Cash',
                type: 'Cash',
                defaultAccount: '1111.001 - Kas Kecil - D',
                configured: true,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          home: const PaymentDraftScreen(
            invoice: 'ACC-SINV-1',
            customer: 'CUST-1',
            customerName: 'Toko Makmur',
            outstanding: 100000,
            available: 60000,
            pendingConfirmation: 40000,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Menunggu konfirmasi: IDR 40,000'), findsOneWidget);
    expect(find.text('Sisa dapat dibayar: IDR 60,000'), findsOneWidget);
    expect(find.text('Outstanding: IDR 100,000'), findsOneWidget);
  });
}
