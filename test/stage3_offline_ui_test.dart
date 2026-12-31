import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/config_providers.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/geo/location_service.dart';
import 'package:sfa_mobile/core/models/outlet.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/visit.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';
import 'package:sfa_mobile/features/visits/checkin_screen.dart';
import 'package:sfa_mobile/features/visits/visit_detail_screen.dart';
import 'package:sfa_mobile/features/outlets/outlet_providers.dart';
import 'package:sfa_mobile/features/visits/visit_providers.dart';
import 'package:sfa_mobile/features/visits/visit_repository.dart';

import 'support/test_owner.dart';

class _DummyApi extends SfaApi {
  _DummyApi()
      : super(
          ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
        );
}

class _OfflineCheckinApi extends _DummyApi {
  @override
  Future<Visit> checkin(Map<String, dynamic> payload) async {
    throw const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
  }
}

class _NoopSyncController extends SyncController {
  @override
  SyncState build() => const SyncState();

  @override
  Future<void> notifyLocalChange() async {}
}

class _FixedLocationService implements LocationService {
  @override
  Future<DeviceLocation> currentPosition() async => DeviceLocation(
        latitude: -5.14,
        longitude: 119.43,
        accuracy: 5,
        isMocked: false,
        timestamp: DateTime(2026, 1, 1, 8),
      );

  @override
  Stream<DeviceLocation> watchPosition({
    required Duration interval,
    required int distanceFilterMeters,
  }) => const Stream.empty();
}

const _localUuid = 'local-visit-uuid';

Visit _localVisit() => const Visit(
      name: _localUuid,
      uuid: _localUuid,
      customer: 'CUST-1',
      customerName: 'Toko Makmur',
      status: 'Checked In',
      geoStatus: 'Menunggu Sinkron',
    );

Future<GoRouter> _pumpVisit(
  WidgetTester tester, {
  required AppDatabase db,
  required SyncRepository syncRepo,
}) async {
  final router = GoRouter(
    initialLocation: '/visit/$_localUuid',
    routes: [
      GoRoute(
        path: '/visit/:name',
        builder: (context, state) => const VisitDetailScreen(name: _localUuid),
      ),
      GoRoute(
        path: '/order-new',
        builder: (context, state) =>
            Text('ORDER ${state.uri.queryParameters['visit']}'),
      ),
      GoRoute(path: '/home', builder: (context, state) => const Text('HOME')),
    ],
  );
  addTearDown(router.dispose);
  await tester.binding.setSurfaceSize(const Size(320, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        visitDetailProvider.overrideWith((ref, name) async => _localVisit()),
        visitRepositoryProvider.overrideWithValue(
          VisitRepository(_DummyApi(), db, testOwner),
        ),
        syncRepositoryProvider.overrideWithValue(syncRepo),
        syncControllerProvider.overrideWith(_NoopSyncController.new),
        locationServiceProvider.overrideWithValue(_FixedLocationService()),
        sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
      ],
      child: MaterialApp.router(
        theme: AppTheme.light(),
        routerConfig: router,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(1.5),
          ),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return router;
}

Future<void> _scrollIntoView(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 12; i++) {
    if (finder.evaluate().isNotEmpty) {
      final center = tester.getCenter(finder.first);
      if (center.dy > 60 && center.dy < 580) return;
    }
    await tester.drag(find.byType(ListView).first, const Offset(0, -180));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets('kunjungan lokal offline: Buat Order memakai UUID kunjungan', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final syncRepo = SyncRepository(_DummyApi(), db, testOwner);
    await _pumpVisit(tester, db: db, syncRepo: syncRepo);

    await tester.scrollUntilVisible(
      find.text('Buat Order'),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Buat Order'));
    await tester.pumpAndSettle();
    expect(find.text('ORDER $_localUuid'), findsOneWidget);
  });

  testWidgets(
    'kunjungan lokal offline: check-out masuk antrean lokal dan menutup kunjungan',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final syncRepo = SyncRepository(_DummyApi(), db, testOwner);
      await _pumpVisit(tester, db: db, syncRepo: syncRepo);

      await _scrollIntoView(tester, find.text('Ambil Lokasi'));
      await tester.tap(find.text('Ambil Lokasi'));
      await tester.pumpAndSettle();
      expect(find.textContaining('-5.140000'), findsOneWidget);

      await _scrollIntoView(tester, find.text('Kirim Check-out'));
      await tester.tap(find.text('Kirim Check-out'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Check-out Tersimpan Offline'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.text('HOME'), findsOneWidget);

      final entries = await db.getOutboxEntries(owner: testOwner);
      expect(entries, hasLength(1));
      expect(entries.single.opType, 'visit_checkout');
      expect(entries.single.payloadJson, contains('"uuid":"$_localUuid"'));
      final cached = await db.getCachedVisit(_localUuid, owner: testOwner);
      expect(cached?.status, 'Completed');
    },
  );

  testWidgets(
    'check-in offline membuat kunjungan lokal dan membuka detail kunjungan',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final syncRepo = SyncRepository(_DummyApi(), db, testOwner);
      final visitRepo = VisitRepository(_OfflineCheckinApi(), db, testOwner);
      final router = GoRouter(
        initialLocation: '/checkin',
        routes: [
          GoRoute(
            path: '/checkin',
            builder: (context, state) =>
                const CheckinScreen(customer: 'CUST-1'),
          ),
          GoRoute(
            path: '/visit/:name',
            builder: (context, state) =>
                Text('VISIT ${state.pathParameters['name']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            outletDetailProvider.overrideWith(
              (ref, customer) async => const OutletDetail(
                outlet: Outlet(name: 'CUST-1', customerName: 'Toko Makmur'),
              ),
            ),
            visitRepositoryProvider.overrideWithValue(visitRepo),
            syncRepositoryProvider.overrideWithValue(syncRepo),
            syncControllerProvider.overrideWith(_NoopSyncController.new),
            locationServiceProvider.overrideWithValue(_FixedLocationService()),
            deviceIdProvider.overrideWith((ref) async => 'device-1'),
            sfaConfigProvider.overrideWithValue(
              const SfaConfig(settings: {'require_photo': false}),
            ),
          ],
          child: MaterialApp.router(
            theme: AppTheme.light(),
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await _scrollIntoView(
        tester,
        find.byKey(const Key('checkinNextToSelfieButton')),
      );
      await tester.tap(find.byKey(const Key('checkinNextToSelfieButton')));
      await tester.pumpAndSettle();
      await _scrollIntoView(
        tester,
        find.byKey(const Key('checkinNextToSubmitButton')),
      );
      await tester.tap(find.byKey(const Key('checkinNextToSubmitButton')));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 600));
      await tester.pumpAndSettle();
      await _scrollIntoView(
        tester,
        find.byKey(const Key('checkinSubmitButton')),
      );
      await tester.tap(find.byKey(const Key('checkinSubmitButton')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('Check-in Tersimpan Offline'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      final cached = await db.getCachedVisits(owner: testOwner);
      expect(cached, hasLength(1));
      expect(cached.single.isLocal, isTrue);
      expect(cached.single.status, 'Checked In');
      expect(find.text('VISIT ${cached.single.name}'), findsOneWidget);
      final outbox = await db.getOutboxEntries(owner: testOwner);
      expect(outbox.single.opType, 'visit_checkin');
      expect(outbox.single.opUuid, cached.single.name);
    },
  );
}
