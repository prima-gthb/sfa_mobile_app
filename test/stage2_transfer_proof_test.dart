import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' show Value;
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
import 'package:sfa_mobile/features/canvass/canvass_repository.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';

import 'support/test_owner.dart';

const _networkError = ApiException(
  message: 'Tidak dapat terhubung ke server.',
  kind: ApiErrorKind.network,
);

class _FakeSfaApi extends SfaApi {
  _FakeSfaApi()
      : super(
          ApiClient(
            serverUrl: 'https://example.test',
            tokenReader: () async => null,
          ),
        );

  ApiException? uploadError;
  ApiException? paymentError;
  String uploadUrl = '/private/files/transfer-proof.jpg';
  final List<String> uploadedFilenames = [];
  final List<Uint8List> uploadedBytes = [];
  Map<String, dynamic>? lastPaymentPayload;
  List<Map<String, dynamic>>? lastPushOperations;
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  final List<Map<String, dynamic>> logs = [];

  @override
  Future<String> uploadPrivateFile(
    Uint8List bytes, {
    required String filename,
  }) async {
    uploadedFilenames.add(filename);
    uploadedBytes.add(bytes);
    if (uploadError != null) throw uploadError!;
    return uploadUrl;
  }

  @override
  Future<PaymentMutationResult> createPaymentDraft(
    Map<String, dynamic> payload,
  ) async {
    lastPaymentPayload = payload;
    if (paymentError != null) throw paymentError!;
    return const PaymentMutationResult(status: 'success');
  }

  @override
  Future<CanvassPaymentMutationResult> canvassCreatePayment(
    Map<String, dynamic> payload,
  ) async {
    lastPaymentPayload = payload;
    if (paymentError != null) throw paymentError!;
    return const CanvassPaymentMutationResult(
      status: 'success',
      payment: PaymentEntryDraft(name: 'ACC-PAY-CV-1', customer: 'CUST-1'),
    );
  }

  @override
  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    lastPushOperations = operations;
    return pushHandler?.call(operations) ??
        const SyncPushResult(total: 0, success: 0, results: []);
  }

  @override
  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async {
    logs.add(payload);
    return {'status': 'success', 'data': {}};
  }
}

Map<String, dynamic> _paymentPayload(String uuid) => {
      'uuid': uuid,
      'customer': 'CUST-1',
      'sales_invoice': 'ACC-SINV-1',
      'amount': 50000,
      'mode_of_payment': 'SFA Bank Transfer',
      'reference_no': 'TRX-1',
    };

Map<String, dynamic> _paymentJson(String name, String uuid) => {
      'name': name,
      'custom_sfa_uuid': uuid,
      'party': 'CUST-1',
      'received_amount': 50000,
      'mode_of_payment': 'SFA Bank Transfer',
      'custom_sfa_transfer_proof': '/private/files/transfer-proof.jpg',
      'docstatus': 0,
      'references': [
        {
          'reference_doctype': 'Sales Invoice',
          'reference_name': 'ACC-SINV-1',
          'allocated_amount': 50000,
        },
      ],
    };

SyncPushResult _successFor(
  List<Map<String, dynamic>> ops,
  String paymentName,
) => SyncPushResult(
  total: ops.length,
  success: ops.length,
  results: [
    for (final op in ops)
      SyncOperationResult(
        opUuid: op['op_uuid'] as String,
        type: op['type'] as String,
        status: 'success',
        data: {
          'payment': _paymentJson(paymentName, op['op_uuid'] as String),
        },
      ),
  ],
);

void main() {
  test('PaymentMode membedakan tunai dan non-tunai', () {
    expect(const PaymentMode(modeOfPayment: 'Cash', type: 'Cash').isCash, isTrue);
    expect(
      const PaymentMode(modeOfPayment: 'Bank Transfer', type: 'Bank').isCash,
      isFalse,
    );
    expect(const PaymentMode(modeOfPayment: 'Lain').isCash, isFalse);
  });

  test('draft pembayaran non-tunai online mengunggah bukti lalu mengirim transfer_proof', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi();
    final repo = BillingRepository(api, SyncRepository(api, db, testOwner));
    final bytes = Uint8List.fromList([1, 2, 3, 4]);

    final outcome = await repo.createDraft(
      _paymentPayload('uid-online'),
      photoBytes: bytes,
      attachmentName: 'transfer_proof_uid-online.jpg',
    );

    expect(outcome.isSynced, isTrue);
    expect(api.uploadedFilenames, ['transfer_proof_uid-online.jpg']);
    expect(api.uploadedBytes.single, bytes);
    expect(api.lastPaymentPayload?['transfer_proof'], api.uploadUrl);
    expect(api.lastPaymentPayload?.containsKey('photo'), isFalse);
    expect(await db.getOutboxEntries(owner: testOwner), isEmpty);
  });

  test('offline foto bukti ikut antrean dan dikirim sebagai transfer_proof', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi()..uploadError = _networkError;
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = BillingRepository(api, syncRepo);
    final bytes = Uint8List.fromList([9, 8, 7]);

    final outcome = await repo.createDraft(
      _paymentPayload('uid-offline'),
      photoBytes: bytes,
      attachmentName: 'transfer_proof_uid-offline.jpg',
    );
    expect(outcome.isPending, isTrue);

    var entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(1));
    expect(entries.single.opType, 'payment_entry_draft');
    expect(entries.single.photoBytes, bytes);
    expect(entries.single.attachmentName, 'transfer_proof_uid-offline.jpg');
    final queuedPayload = Map<String, dynamic>.from(
      jsonDecode(entries.single.payloadJson) as Map,
    );
    expect(queuedPayload.containsKey('transfer_proof'), isFalse);

    api.uploadError = null;
    api.pushHandler = (ops) => _successFor(ops, 'ACC-PAY-2');
    await db.updateOutboxEntry(
      entries.single.opUuid,
      nextAttemptAt: const Value(null),
      owner: testOwner,
    );
    final report = await syncRepo.pushOutbox();
    expect(report.entriesProcessed, 1);
    final sent = api.lastPushOperations!.single['payload'] as Map<String, dynamic>;
    expect(sent['transfer_proof'], api.uploadUrl);
    expect(sent.containsKey('photo'), isFalse);
    entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'synced');
    expect(entries.single.uploadedPhotoUrl, api.uploadUrl);
  });

  test('canvass payment offline memakai field transfer_proof saat lampiran dikirim', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi()..uploadError = _networkError;
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = CanvassRepository(api, syncRepo);
    final bytes = Uint8List.fromList([4, 5, 6]);

    final result = await repo.createPayment(
      {
        'uuid': 'cv-uid-offline',
        'customer': 'CUST-1',
        'sales_invoice': 'ACC-SINV-1',
        'amount': 20000,
        'mode_of_payment': 'SFA Bank Transfer',
        'session': 'CS-1',
      },
      photoBytes: bytes,
      attachmentName: 'transfer_proof_cv-uid-offline.jpg',
    );
    expect(result.status, 'pending');

    api.uploadError = null;
    api.pushHandler = (ops) => _successFor(ops, 'ACC-PAY-CV-2');
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.opType, 'canvass_payment');
    await db.updateOutboxEntry(
      entries.single.opUuid,
      nextAttemptAt: const Value(null),
      owner: testOwner,
    );
    await syncRepo.pushOutbox();
    final sent = api.lastPushOperations!.single['payload'] as Map<String, dynamic>;
    expect(sent['transfer_proof'], api.uploadUrl);
    expect(sent.containsKey('photo'), isFalse);
  });

  testWidgets('PaymentDraftScreen non-tunai wajib foto bukti transfer di 320 dp', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          paymentModesProvider.overrideWith(
            (ref) async => const [
              PaymentMode(
                modeOfPayment: 'SFA Bank Transfer',
                type: 'Bank',
                defaultAccount: '2121.001 - Dp Penjualan - D',
                configured: true,
              ),
            ],
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.5),
            ),
            child: child!,
          ),
          home: const PaymentDraftScreen(
            invoice: 'ACC-SINV-1',
            customer: 'CUST-1',
            customerName: 'Toko Makmur',
            outstanding: 100000,
            available: 60000,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Foto Bukti Transfer *'), findsOneWidget);
    expect(find.byKey(const Key('transferProofButton')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Simpan Draft Pembayaran'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Simpan Draft Pembayaran'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Foto bukti transfer wajib diambil.'), findsOneWidget);
    expect(find.text('Simpan Draft Pembayaran?'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PaymentDraftScreen tunai tidak menampilkan field bukti transfer', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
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
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Foto Bukti Transfer *'), findsNothing);
    expect(find.byKey(const Key('transferProofButton')), findsNothing);
  });
}
