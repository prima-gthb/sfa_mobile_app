import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/billing.dart';
import 'package:sfa_mobile/core/models/canvass.dart';
import 'package:sfa_mobile/core/models/sales_order.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/printer/receipt_data.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/orders/order_detail_screen.dart';
import 'package:sfa_mobile/features/orders/order_providers.dart';
import 'package:sfa_mobile/features/orders/order_repository.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';

import 'support/test_owner.dart';

class _DummySfaApi extends SfaApi {
  _DummySfaApi()
      : super(
          ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
        );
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

  @override
  Future<OrderDetailOutcome> detail(String name) async => detailResult;
}

Future<void> _pumpAt(
  WidgetTester tester,
  Widget child, {
  required Size size,
  double textScale = 1.0,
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
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  test('model order memetakan flag eskalasi, overdue, dan pisah nota', () {
    final result = OrderResult.fromJson({
      'order': {
        'name': 'SAL-ORD-0001',
        'customer': 'CUST-1',
        'docstatus': 0,
        'status': 'Draft',
        'workflow_state': 'Draf',
        'custom_sfa_credit_flag': 1,
        'custom_sfa_split_invoice_flag': 1,
        'custom_sfa_split_invoice_total': 99000,
        'custom_sfa_split_invoice_count': 2,
        'custom_sfa_requires_escalation': 1,
        'custom_sfa_escalation_reason':
            'credit_limit_exceeded, overdue_invoice, split_invoice',
      },
      'warnings': [
        {
          'type': 'credit',
          'code': 'overdue_invoice',
          'message': 'Customer memiliki 1 invoice overdue.',
          'overdue_count': 1,
          'overdue_amount': 50000,
        },
        {
          'type': 'credit',
          'code': 'split_invoice_detected',
          'message': 'Terdeteksi 2 order customer yang sama.',
          'order_count': 2,
          'combined_total': 99000,
        },
      ],
      'actions': [
        {'action': 'Setujui', 'next_state': 'Disetujui'},
      ],
    });
    final order = result.order;
    expect(order.creditFlag, isTrue);
    expect(order.splitInvoiceFlag, isTrue);
    expect(order.splitInvoiceTotal, 99000);
    expect(order.splitInvoiceCount, 2);
    expect(order.requiresEscalation, isTrue);
    expect(order.escalationReason, contains('split_invoice'));
    expect(result.warnings, hasLength(2));
    expect(result.warnings.first.isCredit, isTrue);
    expect(result.warnings.last.orderCount, 2);
    expect(result.warnings.last.combinedTotal, 99000);
    expect(result.canEdit, isTrue);

    final escalation = OrderResult.fromJson({
      'order': {
        'name': 'SAL-ORD-0002',
        'customer': 'CUST-1',
        'docstatus': 0,
        'workflow_state': 'Menunggu Persetujuan Eskalasi',
        'custom_sfa_requires_escalation': 1,
      },
      'editable': false,
    });
    expect(escalation.canEdit, isFalse);
  });

  test('bukti pembayaran 58 mm memuat nomor bukti server dan nominal', () {
    final payment = PaymentEntryDraft.fromJson({
      'name': 'ACC-PAY-0001',
      'custom_sfa_uuid': 'uid-1',
      'custom_sfa_receipt_no': 'SFA-RCPT-20261231-000001',
      'party': 'CUST-1',
      'party_name': 'Toko Makmur',
      'posting_date': '2026-12-31',
      'mode_of_payment': 'Cash',
      'received_amount': 20000,
      'reference_no': 'TRX-1',
      'docstatus': 0,
    });
    expect(payment.receiptNo, 'SFA-RCPT-20261231-000001');
    final data = ReceiptData.fromPayment(payment, companyName: 'Prima Plantation');
    final lines = data.previewLines();
    expect(lines.first.trim(), 'BUKTI PEMBAYARAN');
    expect(lines.any((line) => line.contains('No. Bukti:')), isTrue);
    expect(data.previewText(), contains('SFA-RCPT-20261231-000001'));
    expect(lines.any((line) => line.contains('Toko Makmur')), isTrue);
    expect(lines.any((line) => line.contains('Mode: Cash')), isTrue);
    expect(lines.any((line) => line.contains('Dibayar') && line.contains('20,000')), isTrue);
    expect(lines.every((line) => line.length <= 32), isTrue);
    expect(data.previewText(), isNot(contains('BUKAN FAKTUR')));
  });

  test('retur canvass draft berstatus menunggu supervisor bukan nota final', () {
    final invoice = CanvassInvoice.fromJson({
      'name': 'ACC-SINV-R1',
      'customer': 'CUST-1',
      'docstatus': 0,
      'is_return': 1,
      'workflow_state': 'Menunggu Supervisor',
      'grand_total': -10000,
      'items': [
        {'item_code': 'ITEM-1', 'qty': -1, 'uom': 'Nos', 'rate': 10000},
      ],
    });
    expect(invoice.isDraft, isTrue);
    expect(invoice.workflowState, 'Menunggu Supervisor');
    expect(invoice.isPendingReturn, isTrue);

    final submitted = CanvassInvoice.fromJson({
      'name': 'ACC-SINV-R2',
      'customer': 'CUST-1',
      'docstatus': 1,
      'is_return': 1,
      'workflow_state': 'Diterima Gudang',
    });
    expect(submitted.isPendingReturn, isFalse);

    final session = CanvassSession.fromJson({
      'name': 'CS-1',
      'status': 'Open',
      'pending_returns': [
        {
          'name': 'ACC-SINV-R1',
          'customer': 'CUST-1',
          'docstatus': 0,
          'is_return': 1,
          'workflow_state': 'Menunggu Supervisor',
        },
      ],
    });
    expect(session.pendingReturns, hasLength(1));
    expect(session.pendingReturns.single.isPendingReturn, isTrue);
  });

  testWidgets(
    'OrderDetailScreen 320 dp skala 1.5: banner eskalasi dan tanpa aksi approval mobile',
    (tester) async {
      final result = OrderResult.fromJson({
        'order': {
          'name': 'SAL-ORD-ESC',
          'customer': 'CUST-1',
          'customer_name': 'Toko Makmur',
          'status': 'Draft',
          'workflow_state': 'Menunggu Persetujuan Eskalasi',
          'docstatus': 0,
          'currency': 'IDR',
          'grand_total': 60000,
          'rounded_total': 60000,
          'custom_sfa_requires_escalation': 1,
          'custom_sfa_split_invoice_flag': 1,
          'custom_sfa_split_invoice_total': 60000,
          'custom_sfa_split_invoice_count': 2,
          'custom_sfa_escalation_reason': 'credit_limit_exceeded, split_invoice',
          'items': [
            {
              'item_code': 'A1',
              'item_name': 'Kopi Bubuk',
              'qty': 3,
              'uom': 'Nos',
              'rate': 10000,
              'amount': 30000,
            },
          ],
        },
        'warnings': [
          {
            'type': 'credit',
            'code': 'split_invoice_detected',
            'message': 'Terdeteksi 2 order customer yang sama dalam periode pendek.',
            'order_count': 2,
            'combined_total': 60000,
          },
        ],
        'actions': [
          {'action': 'Setujui', 'next_state': 'Disetujui'},
          {'action': 'Tolak', 'next_state': 'Ditolak'},
        ],
        'editable': false,
      });
      final detail = OrderDetailOutcome(result: result);
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final repo = _FakeOrderRepository(detail);
      await _pumpAt(
        tester,
        const OrderDetailScreen(name: 'SAL-ORD-ESC'),
        size: const Size(320, 640),
        textScale: 1.5,
        overrides: [
          orderDetailProvider.overrideWith((ref, name) async => detail),
          orderRepositoryProvider.overrideWithValue(repo),
        ],
      );
      expect(
        find.textContaining('persetujuan eskalasi Sales Manager'),
        findsOneWidget,
      );
      expect(find.text('Eskalasi'), findsOneWidget);
      expect(find.byKey(const Key('orderWorkflowButton-Setujui')), findsNothing);
      expect(find.byKey(const Key('orderWorkflowButton-Tolak')), findsNothing);
      expect(find.text('Setujui'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
