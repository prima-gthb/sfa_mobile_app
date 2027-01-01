import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/config_providers.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/attendance.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/models/today_route.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/models/visit.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/attendance/attendance_providers.dart';
import 'package:sfa_mobile/features/home/home_shell.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';
import 'package:sfa_mobile/features/visits/visit_providers.dart';

import 'support/test_owner.dart';

class _FakeApi extends SfaApi {
  _FakeApi()
      : super(
          ApiClient(
            serverUrl: 'https://example.test',
            tokenReader: () async => null,
          ),
        );

  final List<List<Map<String, dynamic>>> pushCalls = [];
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;

  @override
  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    pushCalls.add(operations);
    return pushHandler!(operations);
  }

  @override
  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async =>
      {'status': 'success', 'data': {}};
}

Map<String, dynamic> _visitJson(
  String name,
  String uuid, {
  String status = 'Checked In',
}) => {
  'name': name,
  'uuid': uuid,
  'customer': 'CUST-$uuid',
  'customer_name': 'Outlet $uuid',
  'status': status,
  'geo_status': 'Within Radius',
  'checkin_time': '2027-01-01T08:00:00Z',
};

SyncPushResult _successFor(List<Map<String, dynamic>> ops) {
  final results = <SyncOperationResult>[];
  for (final op in ops) {
    final uuid = op['op_uuid'] as String;
    final type = op['type'] as String;
    final payload = Map<String, dynamic>.from(op['payload'] as Map);
    if (type == 'visit_checkin') {
      final local = payload['uuid'] as String;
      results.add(
        SyncOperationResult(
          opUuid: uuid,
          type: type,
          status: 'success',
          data: _visitJson('SV-$local', local),
        ),
      );
    } else if (type == 'visit_checkout') {
      final name = payload['name'] as String;
      results.add(
        SyncOperationResult(
          opUuid: uuid,
          type: type,
          status: 'success',
          data: _visitJson(name, name, status: 'Completed'),
        ),
      );
    } else {
      results.add(
        SyncOperationResult(
          opUuid: uuid,
          type: type,
          status: 'success',
          data: {
            'order': {
              'name': 'SO-$uuid',
              'uuid': uuid,
              'customer': payload['customer'],
              'status': 'Draft',
              'docstatus': 0,
              'grand_total': 10000,
              'items': const [],
            },
          },
        ),
      );
    }
  }
  return SyncPushResult(
    total: results.length,
    success: results.length,
    results: results,
  );
}

Future<void> _enqueueVisit(
  SyncRepository repo, {
  required String uuid,
}) async {
  await repo.enqueue(
    opType: 'visit_checkin',
    opUuid: uuid,
    payload: {'uuid': uuid, 'customer': 'CUST-$uuid'},
  );
  await repo.enqueue(
    opType: 'sales_order',
    opUuid: 'order-$uuid',
    payload: {
      'uuid': 'order-$uuid',
      'customer': 'CUST-$uuid',
      'store_visit': uuid,
      'items': const [],
    },
  );
  await repo.enqueue(
    opType: 'visit_checkout',
    opUuid: 'checkout-$uuid',
    payload: {
      'uuid': uuid,
      'latitude': -5.14,
      'longitude': 119.43,
      'has_order': 1,
    },
  );
}

void main() {
  test('push offline diproses kronologis per kunjungan dengan mapping UUID', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi()..pushHandler = _successFor;
    final repo = SyncRepository(api, db, testOwner);
    await _enqueueVisit(repo, uuid: 'visit-a');
    await _enqueueVisit(repo, uuid: 'visit-b');
    await db.cacheVisits([
      Visit.fromJson(_visitJson('visit-a', 'visit-a')),
      Visit.fromJson(_visitJson('visit-b', 'visit-b')),
    ], owner: testOwner);

    final report = await repo.pushOutbox();
    expect(report.entriesProcessed, 6);
    expect(api.pushCalls, hasLength(4));
    final flattened = [
      for (final call in api.pushCalls)
        for (final op in call) op['type'] as String,
    ];
    expect(flattened, [
      'visit_checkin',
      'sales_order',
      'visit_checkout',
      'visit_checkin',
      'sales_order',
      'visit_checkout',
    ]);
    final firstOrder = api.pushCalls[1].firstWhere(
      (op) => op['type'] == 'sales_order',
    );
    expect((firstOrder['payload'] as Map)['store_visit'], 'SV-visit-a');
    final firstCheckout = api.pushCalls[1].firstWhere(
      (op) => op['type'] == 'visit_checkout',
    );
    expect((firstCheckout['payload'] as Map)['name'], 'SV-visit-a');
    expect((firstCheckout['payload'] as Map).containsKey('uuid'), isFalse);

    final secondOrder = api.pushCalls[3].firstWhere(
      (op) => op['type'] == 'sales_order',
    );
    expect((secondOrder['payload'] as Map)['store_visit'], 'SV-visit-b');
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.every((e) => e.status == 'synced'), isTrue);
    expect(await db.getCachedVisit('visit-a', owner: testOwner), isNull);
    expect(await db.getCachedVisit('visit-b', owner: testOwner), isNull);
    expect(await db.getCachedVisit('SV-visit-a', owner: testOwner), isNotNull);
    expect(await db.getCachedVisit('SV-visit-b', owner: testOwner), isNotNull);
  });

  test('kegagalan satu kunjungan menahan antrean berikutnya dengan pesan jelas', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final repo = SyncRepository(api, db, testOwner);
    await _enqueueVisit(repo, uuid: 'visit-fail');
    await _enqueueVisit(repo, uuid: 'visit-next');
    api.pushHandler = (ops) => SyncPushResult(
      total: ops.length,
      failed: ops.length,
      results: [
        for (final op in ops)
          SyncOperationResult(
            opUuid: op['op_uuid'] as String,
            type: op['type'] as String,
            status: 'failed',
            message: 'Masih ada kunjungan berstatus Checked In: SV-OLD.',
          ),
      ],
    );

    final report = await repo.pushOutbox(maxRetries: 3);
    expect(report.entriesProcessed, 1);
    expect(api.pushCalls, hasLength(1));
    expect(api.pushCalls.single.single['type'], 'visit_checkin');
    final held = await db.getOutboxEntries(owner: testOwner);
    final checkin = held.firstWhere((e) => e.opUuid == 'visit-fail');
    expect(checkin.status, 'pending');
    expect(checkin.nextAttemptAt, isNotNull);
    for (final entry in held.where((e) => e.opUuid != 'visit-fail')) {
      expect(entry.status, 'pending');
      expect(entry.lastError, contains('Ditahan:'));
      expect(entry.lastError, contains('Masih ada kunjungan'));
    }
    expect(await db.activeOutboxCount(testOwner), 6);

    final before = DateTime.now().subtract(const Duration(seconds: 1));
    await db.updateOutboxEntry(
      'visit-fail',
      nextAttemptAt: Value(before),
      owner: testOwner,
    );
    api.pushHandler = _successFor;
    final recovered = await repo.pushOutbox(maxRetries: 3);
    expect(recovered.entriesProcessed, 6);
    expect(api.pushCalls, hasLength(5));
    expect(
      (await db.getOutboxEntries(owner: testOwner)).every(
        (e) => e.status == 'synced',
      ),
      isTrue,
    );
    expect(
      api.pushCalls
          .skip(1)
          .map((c) => c.map((o) => o['type']).toList())
          .toList(),
      [
        ['visit_checkin'],
        ['sales_order', 'visit_checkout'],
        ['visit_checkin'],
        ['sales_order', 'visit_checkout'],
      ],
    );
  });

  testWidgets('HomeTab menampilkan kunjungan aktif dan tombol check-out', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) =>
              const Scaffold(body: HomeTab()),
        ),
        GoRoute(
          path: '/visit/:name',
          builder: (context, state) =>
              Text('VISIT ${state.pathParameters['name']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          activeVisitProvider.overrideWith(
            (ref) async => Visit.fromJson(
              _visitJson('SV-100', 'uuid-100'),
            ),
          ),
          todayRouteProvider.overrideWith(
            (ref) async => TodayRoute(fetchedAt: DateTime(2027, 1, 1)),
          ),
          attendanceStatusProvider.overrideWith(
            (ref) async => const AttendanceStatus(clockedIn: false),
          ),
          userProfileProvider.overrideWithValue(
            const UserProfile(
              user: 'sales@example.test',
              fullName: 'Sales Satu',
              roles: ['Sales User'],
              salesPerson: 'SP-1',
            ),
          ),
          sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
        ],
        child: MaterialApp.router(
          theme: AppTheme.light(),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('activeVisitCard')), findsOneWidget);
    expect(find.textContaining('Kunjungan aktif'), findsOneWidget);
    expect(find.textContaining('Outlet uuid-100'), findsOneWidget);
    await tester.tap(find.byKey(const Key('activeVisitCheckoutButton')));
    await tester.pumpAndSettle();
    expect(find.text('VISIT SV-100'), findsOneWidget);
  });
}
