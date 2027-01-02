import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/canvass.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/core/utils/format.dart';
import 'package:sfa_mobile/features/auth/auth_controller.dart';
import 'package:sfa_mobile/features/canvass/canvass_providers.dart';
import 'package:sfa_mobile/features/canvass/canvass_repository.dart';
import 'package:sfa_mobile/features/canvass/canvass_screen.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';

import 'support/test_owner.dart';

class _DummyApi extends SfaApi {
  _DummyApi()
    : super(
        ApiClient(
          serverUrl: 'https://example.test',
          tokenReader: () async => null,
        ),
      );
}

class _FakeCanvassRepository extends CanvassRepository {
  _FakeCanvassRepository(
    AppDatabase db, {
    required this.session,
    this.freshSession,
    this.blockers = const [],
    this.throwBlockers = false,
    this.throwDetail = false,
  }) : super(_DummyApi(), SyncRepository(_DummyApi(), db, testOwner));

  final CanvassSession session;
  CanvassSession? freshSession;
  List<SyncOutboxEntry> blockers;
  bool throwBlockers;
  bool throwDetail;
  int blockerCalls = 0;
  int detailCalls = 0;
  int closeCalls = 0;
  double? lastDeposited;

  @override
  Future<CanvassSession?> current() async => session;

  @override
  Future<CanvassSession> sessionDetail(String name) async {
    detailCalls++;
    if (throwDetail) {
      throw const ApiException(
        message: 'Tidak dapat terhubung ke server.',
        kind: ApiErrorKind.network,
      );
    }
    return freshSession ?? session;
  }

  @override
  Future<List<SyncOutboxEntry>> sessionBlockers(CanvassSession session) async {
    blockerCalls++;
    if (throwBlockers) throw StateError('database tidak tersedia');
    return blockers;
  }

  @override
  Future<CanvassSessionMutationResult> closeSession({
    required String name,
    required double depositedAmount,
    List<CanvassDeposit> deposits = const [],
    String? notes,
  }) async {
    closeCalls++;
    lastDeposited = depositedAmount;
    return CanvassSessionMutationResult(
      status: 'success',
      session: CanvassSession.fromJson(_sessionJson(status: 'Closed')),
    );
  }

  @override
  Future<CanvassWarehouses> warehouses() async => const CanvassWarehouses();

  @override
  Future<CanvassStockResult> vehicleStock({
    String? session,
    String? warehouse,
  }) async => const CanvassStockResult();
}

class _FakeSyncController extends SyncController {
  _FakeSyncController({
    this.report = const SyncPushReport(),
    this.throwError = false,
  });

  SyncPushReport? report;
  bool throwError;
  int syncCalls = 0;
  bool? lastPull;

  @override
  SyncState build() => const SyncState();

  @override
  Future<SyncPushReport?> syncNow({bool pull = true}) async {
    syncCalls++;
    lastPull = pull;
    if (throwError) throw StateError('sync gagal');
    return report;
  }
}

class _FakeAuthController extends AuthController {
  @override
  AuthState build() => AuthState(
    status: AuthStatus.loggedIn,
    serverUrl: testOwner.server,
    tokens: const OAuthTokens(accessToken: 'token'),
    profile: const UserProfile(
      user: 'canvasser@example.test',
      fullName: 'Canvasser',
      roles: ['Sales User', 'Canvasser'],
      isSfaUser: true,
    ),
    config: const SfaConfig(settings: {}),
  );
}

Map<String, dynamic> _sessionJson({
  String status = 'Open',
  double cashExpected = 70000,
  String name = 'CS-2026-00001',
}) => {
  'name': name,
  'uuid': 'uid-session',
  'status': status,
  'vehicle_warehouse': 'WH-Vehicle',
  'opening_cash': 50000,
  'cash_expected': cashExpected,
};

SyncOutboxEntry _entry({
  required String opUuid,
  required String opType,
  String status = 'review',
  String payload = '{}',
  String? lastError,
}) => SyncOutboxEntry(
  ownerServer: testOwner.server,
  ownerUser: testOwner.user,
  opUuid: opUuid,
  opType: opType,
  payloadJson: payload,
  status: status,
  attempts: 1,
  lastError: lastError,
  createdAt: DateTime(2027, 1, 1),
  updatedAt: DateTime(2027, 1, 1),
);

Future<void> _pump(
  WidgetTester tester, {
  required AppDatabase db,
  required _FakeCanvassRepository repository,
  required _FakeSyncController sync,
  required CanvassSession session,
}) async {
  await tester.binding.setSurfaceSize(const Size(420, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        authControllerProvider.overrideWith(_FakeAuthController.new),
        canvassRepositoryProvider.overrideWithValue(repository),
        canvassCurrentProvider.overrideWith((ref) async => session),
        canvassVehicleStockProvider.overrideWith(
          (ref, name) async => const CanvassStockResult(),
        ),
        syncControllerProvider.overrideWith(() => sync),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const CanvassScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tutup sesi mencoba sync lalu memblokir bila antrean sesi tersisa', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final session = CanvassSession.fromJson(_sessionJson());
    final repo = _FakeCanvassRepository(
      db,
      session: session,
      blockers: [
        _entry(
          opUuid: 'inv-1',
          opType: 'canvass_invoice',
          status: 'review',
          lastError: 'Sesi canvass harus berstatus Open (status Closed).',
        ),
        _entry(
          opUuid: 'pay-1',
          opType: 'canvass_payment',
          status: 'conflict',
        ),
      ],
    );
    final sync = _FakeSyncController();

    await _pump(tester, db: db, repository: repo, sync: sync, session: session);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tutup Sesi'));
    await tester.pumpAndSettle();

    expect(sync.syncCalls, 1);
    expect(sync.lastPull, isFalse);
    expect(repo.blockerCalls, 1);
    expect(repo.detailCalls, 0);
    expect(repo.closeCalls, 0);
    expect(find.text('Sesi Belum Dapat Ditutup'), findsOneWidget);
    expect(find.textContaining('canvass_invoice'), findsOneWidget);
    expect(find.textContaining('canvass_payment'), findsOneWidget);
    expect(find.textContaining('inv-1'), findsOneWidget);
    expect(find.textContaining('pay-1'), findsOneWidget);
    expect(find.textContaining('review'), findsOneWidget);
    expect(find.textContaining('conflict'), findsOneWidget);
    expect(find.textContaining('keputusan server'), findsOneWidget);
    expect(find.text('Jumlah Setoran'), findsNothing);

    await tester.tap(find.text('Mengerti'));
    await tester.pumpAndSettle();
    expect(find.text('Sesi Belum Dapat Ditutup'), findsNothing);
  });

  testWidgets('tutup sesi tidak berjalan bila status antrean tidak dapat dipastikan', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final session = CanvassSession.fromJson(_sessionJson());
    final repo = _FakeCanvassRepository(db, session: session);
    final sync = _FakeSyncController(report: null);

    await _pump(tester, db: db, repository: repo, sync: sync, session: session);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tutup Sesi'));
    await tester.pumpAndSettle();

    expect(sync.syncCalls, 1);
    expect(repo.blockerCalls, 0);
    expect(repo.detailCalls, 0);
    expect(repo.closeCalls, 0);
    expect(
      find.text('Status antrean belum dapat dipastikan. Sesi tidak ditutup.'),
      findsOneWidget,
    );
    expect(find.text('Tutup Sesi Canvass'), findsNothing);

    final failingRepo = _FakeCanvassRepository(
      db,
      session: session,
      throwBlockers: true,
    );
    final sync2 = _FakeSyncController();
    await _pump(
      tester,
      db: db,
      repository: failingRepo,
      sync: sync2,
      session: session,
    );
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tutup Sesi'));
    await tester.pumpAndSettle();
    expect(failingRepo.closeCalls, 0);
    expect(find.text('Tutup Sesi Canvass'), findsNothing);
  });

  testWidgets('sync gagal menutup tetap memblokir penutupan sesi', (tester) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final session = CanvassSession.fromJson(_sessionJson());
    final repo = _FakeCanvassRepository(db, session: session);
    final sync = _FakeSyncController(throwError: true);

    await _pump(tester, db: db, repository: repo, sync: sync, session: session);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tutup Sesi'));
    await tester.pumpAndSettle();

    expect(repo.closeCalls, 0);
    expect(repo.detailCalls, 0);
    expect(find.text('Tutup Sesi Canvass'), findsNothing);
  });

  testWidgets('gagal memuat sesi terbaru setelah sync tidak menutup sesi', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final session = CanvassSession.fromJson(_sessionJson());
    final repo = _FakeCanvassRepository(
      db,
      session: session,
      throwDetail: true,
    );
    final sync = _FakeSyncController();

    await _pump(tester, db: db, repository: repo, sync: sync, session: session);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tutup Sesi'));
    await tester.pumpAndSettle();

    expect(repo.detailCalls, 1);
    expect(repo.closeCalls, 0);
    expect(
      find.text('Data sesi terbaru belum dapat dimuat. Sesi tidak ditutup.'),
      findsOneWidget,
    );
    expect(find.text('Tutup Sesi Canvass'), findsNothing);
  });

  testWidgets('nilai setoran default dihitung ulang setelah sync', (tester) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final session = CanvassSession.fromJson(_sessionJson(cashExpected: 70000));
    final fresh = CanvassSession.fromJson(_sessionJson(cashExpected: 95000));
    final repo = _FakeCanvassRepository(
      db,
      session: session,
      freshSession: fresh,
    );
    final sync = _FakeSyncController();

    await _pump(tester, db: db, repository: repo, sync: sync, session: session);
    await tester.tap(find.widgetWithText(OutlinedButton, 'Tutup Sesi'));
    await tester.pumpAndSettle();

    expect(sync.syncCalls, 1);
    expect(repo.detailCalls, 1);
    final field = tester.widget<TextField>(
      find.byKey(const Key('canvassDepositField')),
    );
    expect(parseRupiahInput(field.controller!.text), 95000);

    await tester.tap(find.widgetWithText(FilledButton, 'Tutup Sesi'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmCloseCanvassButton')));
    await tester.pumpAndSettle();

    expect(repo.closeCalls, 1);
    expect(repo.lastDeposited, 95000);
  });

  test('sessionBlockingEntries hanya mengambil antrean aktif milik sesi', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final syncRepo = SyncRepository(_DummyApi(), db, testOwner);
    Future<void> add(
      String uuid,
      String type,
      Map<String, dynamic> payload, {
      String status = 'pending',
    }) async {
      await syncRepo.enqueue(opType: type, payload: payload, opUuid: uuid);
      if (status != 'pending') {
        await db.updateOutboxEntry(
          uuid,
          owner: testOwner,
          status: Value(status),
        );
      }
    }

    await add('inv-review', 'canvass_invoice', {'session': 'CS-1'}, status: 'review');
    await add('pay-failed', 'canvass_payment', {'session': 'uid-session'}, status: 'failed');
    await add(
      'ret-conflict',
      'canvass_return',
      {'canvass_session': 'CS-1'},
      status: 'conflict',
    );
    await add('inv-pending', 'canvass_invoice', {'session': 'CS-1'});
    await add('inv-synced', 'canvass_invoice', {'session': 'CS-1'}, status: 'synced');
    await add('inv-archived', 'canvass_invoice', {'session': 'CS-1'}, status: 'archived');
    await add('inv-other-session', 'canvass_invoice', {'session': 'CS-2'});
    await add('visit-1', 'visit_checkin', {'uuid': 'visit-1', 'customer': 'CUST-1'});

    final blockers = await syncRepo.sessionBlockingEntries(
      'CS-1',
      sessionUuid: 'uid-session',
    );
    expect(
      blockers.map((e) => e.opUuid).toSet(),
      {'inv-review', 'pay-failed', 'ret-conflict', 'inv-pending'},
    );
  });
}
