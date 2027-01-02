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

  test('kunjungan gagal tidak menahan transaksi lain di antrean', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final repo = SyncRepository(api, db, testOwner);
    await _enqueueVisit(repo, uuid: 'visit-gagal');
    await repo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-lain',
      payload: {'uuid': 'order-lain', 'customer': 'CUST-2', 'items': const []},
    );
    await repo.enqueue(
      opType: 'attendance_checkin',
      opUuid: 'absen-masuk',
      payload: {'uuid': 'absen-masuk', 'device_time': '2027-01-01T08:00:00Z'},
    );
    await repo.enqueue(
      opType: 'attendance_checkout',
      opUuid: 'absen-pulang',
      payload: {'uuid': 'absen-pulang', 'device_time': '2027-01-01T17:00:00Z'},
    );
    api.pushHandler = (ops) {
      final results = <SyncOperationResult>[];
      for (final op in ops) {
        final uuid = op['op_uuid'] as String;
        final type = op['type'] as String;
        if (type == 'visit_checkin') {
          results.add(
            SyncOperationResult(
              opUuid: uuid,
              type: type,
              status: 'failed',
              message: 'Foto check-in tidak valid.',
            ),
          );
          continue;
        }
        results.add(
          SyncOperationResult(
            opUuid: uuid,
            type: type,
            status: 'success',
            data: type.startsWith('visit')
                ? _visitJson('SV-$uuid', uuid)
                : {
                    'order': {
                      'name': 'SO-$uuid',
                      'uuid': uuid,
                      'customer': 'CUST-2',
                      'status': 'Draft',
                      'docstatus': 0,
                      'grand_total': 10000,
                      'items': const [],
                    },
                  },
          ),
        );
      }
      return SyncPushResult(
        total: results.length,
        success: results.where((r) => r.isSuccess).length,
        failed: results.where((r) => r.isFailed).length,
        results: results,
      );
    };

    final report = await repo.pushOutbox();
    final entries = await db.getOutboxEntries(owner: testOwner);
    final byUuid = {for (final e in entries) e.opUuid: e};
    expect(report.entriesProcessed, 4);
    expect(byUuid['visit-gagal']!.status, 'pending');
    expect(byUuid['visit-gagal']!.attempts, 1);
    expect(byUuid['order-visit-gagal']!.status, 'pending');
    expect(byUuid['order-visit-gagal']!.lastError, contains('Ditahan:'));
    expect(byUuid['checkout-visit-gagal']!.status, 'pending');
    expect(byUuid['checkout-visit-gagal']!.lastError, contains('Ditahan:'));
    expect(byUuid['order-lain']!.status, 'synced');
    expect(byUuid['absen-masuk']!.status, 'synced');
    expect(byUuid['absen-pulang']!.status, 'synced');
    final flattened = [
      for (final call in api.pushCalls)
        for (final op in call) op['op_uuid'] as String,
    ];
    expect(
      flattened.indexOf('absen-masuk'),
      lessThan(flattened.indexOf('absen-pulang')),
    );
  });

  test('konflik order kunjungan hanya menahan entri visit key yang sama', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final repo = SyncRepository(api, db, testOwner);
    await repo.enqueue(
      opType: 'visit_checkin',
      opUuid: 'visit-konflik',
      payload: {'uuid': 'visit-konflik', 'customer': 'CUST-1'},
    );
    await repo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-visit-konflik',
      payload: {
        'uuid': 'order-visit-konflik',
        'customer': 'CUST-1',
        'store_visit': 'visit-konflik',
        'items': const [],
      },
    );
    api.pushHandler = (ops) {
      final results = <SyncOperationResult>[];
      for (final op in ops) {
        final uuid = op['op_uuid'] as String;
        final type = op['type'] as String;
        if (type == 'sales_order') {
          results.add(
            SyncOperationResult(
              opUuid: uuid,
              type: type,
              status: 'conflict',
              message: 'Payload berbeda',
              data: const {},
            ),
          );
        } else {
          results.add(
            SyncOperationResult(
              opUuid: uuid,
              type: type,
              status: 'success',
              data: _visitJson('SV-$uuid', uuid),
            ),
          );
        }
      }
      return SyncPushResult(
        total: results.length,
        success: results.where((r) => r.isSuccess).length,
        conflict: results.where((r) => r.isConflict).length,
        results: results,
      );
    };
    await repo.pushOutbox();

    await repo.enqueue(
      opType: 'visit_checkout',
      opUuid: 'checkout-visit-konflik',
      payload: {
        'name': 'SV-visit-konflik',
        'latitude': -5.14,
        'longitude': 119.43,
      },
    );
    await repo.enqueue(
      opType: 'payment_entry_draft',
      opUuid: 'bayar-visit-konflik',
      payload: {
        'uuid': 'bayar-visit-konflik',
        'store_visit': 'SV-visit-konflik',
        'customer': 'CUST-1',
        'amount': 20000,
      },
    );
    await repo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-bebas',
      payload: {'uuid': 'order-bebas', 'customer': 'CUST-3', 'items': const []},
    );
    api.pushHandler = _successFor;

    final report = await repo.pushOutbox();
    final entries = await db.getOutboxEntries(owner: testOwner);
    final byUuid = {for (final e in entries) e.opUuid: e};
    expect(report.entriesProcessed, 1);
    expect(byUuid['order-visit-konflik']!.status, 'conflict');
    expect(byUuid['checkout-visit-konflik']!.status, 'pending');
    expect(byUuid['checkout-visit-konflik']!.attempts, 0);
    expect(byUuid['checkout-visit-konflik']!.lastError, contains('Ditahan:'));
    expect(byUuid['bayar-visit-konflik']!.status, 'pending');
    expect(byUuid['bayar-visit-konflik']!.lastError, contains('Ditahan:'));
    expect(byUuid['order-bebas']!.status, 'synced');
    expect(
      api.pushCalls.last.map((op) => op['op_uuid']).toList(),
      ['order-bebas'],
    );
  });

  test(
    'check-in kunjungan berikutnya menunggu kunjungan sebelumnya yang masih terbuka',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeApi();
      final repo = SyncRepository(api, db, testOwner);
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-a',
        payload: {'uuid': 'visit-a', 'customer': 'CUST-A'},
      );
      await repo.enqueue(
        opType: 'visit_checkout',
        opUuid: 'checkout-visit-a',
        payload: {
          'uuid': 'visit-a',
          'latitude': -5.14,
          'longitude': 119.43,
        },
      );
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-b',
        payload: {'uuid': 'visit-b', 'customer': 'CUST-B'},
      );
      var failCheckout = true;
      api.pushHandler = (ops) {
        final results = <SyncOperationResult>[];
        for (final op in ops) {
          final uuid = op['op_uuid'] as String;
          final type = op['type'] as String;
          if (type == 'visit_checkout' && failCheckout) {
            results.add(
              SyncOperationResult(
                opUuid: uuid,
                type: type,
                status: 'failed',
                message: 'Server sibuk',
              ),
            );
            continue;
          }
          results.add(
            SyncOperationResult(
              opUuid: uuid,
              type: type,
              status: 'success',
              data: _visitJson(
                type == 'visit_checkin' ? 'SV-$uuid' : 'SV-visit-a',
                uuid,
                status: type == 'visit_checkout' ? 'Completed' : 'Checked In',
              ),
            ),
          );
        }
        return SyncPushResult(
          total: results.length,
          success: results.where((r) => r.isSuccess).length,
          failed: results.where((r) => r.isFailed).length,
          results: results,
        );
      };

      final first = await repo.pushOutbox();
      expect(first.entriesProcessed, 2);
      expect(
        api.pushCalls.map((c) => c.single['type']).toList(),
        ['visit_checkin', 'visit_checkout'],
      );
      var entries = await db.getOutboxEntries(owner: testOwner);
      var byUuid = {for (final e in entries) e.opUuid: e};
      expect(byUuid['visit-b']!.status, 'pending');
      expect(byUuid['visit-b']!.attempts, 0);
      expect(byUuid['visit-b']!.nextAttemptAt, isNull);
      expect(byUuid['visit-b']!.lastError, contains('Ditahan:'));
      expect(
        byUuid['visit-b']!.lastError,
        contains('masih terbuka di server'),
      );

      failCheckout = false;
      await db.updateOutboxEntry(
        'checkout-visit-a',
        nextAttemptAt: Value(
          DateTime.now().subtract(const Duration(seconds: 1)),
        ),
        owner: testOwner,
      );
      await repo.pushOutbox();
      entries = await db.getOutboxEntries(owner: testOwner);
      byUuid = {for (final e in entries) e.opUuid: e};
      expect(entries.every((e) => e.status == 'synced'), isTrue);
      expect(byUuid['visit-b']!.attempts, 0);
    },
  );

  test(
    'order atau pembayaran gagal pada kunjungan yang sudah check-out online tidak menahan check-in berikutnya',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeApi();
      final repo = SyncRepository(api, db, testOwner);
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-a',
        payload: {'uuid': 'visit-a', 'customer': 'CUST-A'},
      );
      api.pushHandler = _successFor;
      await repo.pushOutbox();
      await repo.enqueue(
        opType: 'sales_order',
        opUuid: 'order-visit-a',
        payload: {
          'uuid': 'order-visit-a',
          'customer': 'CUST-A',
          'store_visit': 'SV-visit-a',
          'items': const [],
        },
      );
      await repo.enqueue(
        opType: 'payment_entry_draft',
        opUuid: 'bayar-visit-a',
        payload: {
          'uuid': 'bayar-visit-a',
          'customer': 'CUST-A',
          'store_visit': 'SV-visit-a',
          'amount': 15000,
        },
      );
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-b',
        payload: {'uuid': 'visit-b', 'customer': 'CUST-B'},
      );
      api.pushHandler = (ops) {
        final results = <SyncOperationResult>[];
        for (final op in ops) {
          final uuid = op['op_uuid'] as String;
          final type = op['type'] as String;
          if (type == 'sales_order' || type == 'payment_entry_draft') {
            results.add(
              SyncOperationResult(
                opUuid: uuid,
                type: type,
                status: 'failed',
                message: 'Server sibuk',
              ),
            );
            continue;
          }
          results.add(
            SyncOperationResult(
              opUuid: uuid,
              type: type,
              status: 'success',
              data: _visitJson('SV-$uuid', uuid),
            ),
          );
        }
        return SyncPushResult(
          total: results.length,
          success: results.where((r) => r.isSuccess).length,
          failed: results.where((r) => r.isFailed).length,
          results: results,
        );
      };

      await repo.pushOutbox();

      final entries = await db.getOutboxEntries(owner: testOwner);
      final byUuid = {for (final e in entries) e.opUuid: e};
      expect(byUuid['order-visit-a']!.status, 'pending');
      expect(byUuid['bayar-visit-a']!.status, 'pending');
      expect(byUuid['visit-b']!.status, 'synced');
      final flattened = [
        for (final call in api.pushCalls)
          for (final op in call) op['type'] as String,
      ];
      expect(flattened, contains('visit_checkin'));
      expect(
        api.pushCalls.any(
          (call) => call.any((op) => op['op_uuid'] == 'visit-b'),
        ),
        isTrue,
      );
    },
  );

  test(
    'penolakan kunjungan masih Checked In tetap tanpa attempts saat transaksi lain gagal',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeApi();
      final repo = SyncRepository(api, db, testOwner);
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-a',
        payload: {'uuid': 'visit-a', 'customer': 'CUST-A'},
      );
      api.pushHandler = _successFor;
      await repo.pushOutbox();
      await repo.enqueue(
        opType: 'sales_order',
        opUuid: 'order-visit-a',
        payload: {
          'uuid': 'order-visit-a',
          'customer': 'CUST-A',
          'store_visit': 'SV-visit-a',
          'items': const [],
        },
      );
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-b',
        payload: {'uuid': 'visit-b', 'customer': 'CUST-B'},
      );
      api.pushHandler = (ops) {
        final results = <SyncOperationResult>[];
        for (final op in ops) {
          final uuid = op['op_uuid'] as String;
          final type = op['type'] as String;
          if (type == 'sales_order') {
            results.add(
              SyncOperationResult(
                opUuid: uuid,
                type: type,
                status: 'failed',
                message: 'Server sibuk',
              ),
            );
            continue;
          }
          results.add(
            SyncOperationResult(
              opUuid: uuid,
              type: type,
              status: 'failed',
              message: 'Masih ada kunjungan berstatus Checked In: SV-visit-a.',
            ),
          );
        }
        return SyncPushResult(
          total: results.length,
          success: 0,
          failed: results.length,
          results: results,
        );
      };

      await repo.pushOutbox(maxRetries: 2);

      final entries = await db.getOutboxEntries(owner: testOwner);
      final byUuid = {for (final e in entries) e.opUuid: e};
      expect(byUuid['visit-b']!.status, 'pending');
      expect(byUuid['visit-b']!.attempts, 0);
      expect(byUuid['visit-b']!.nextAttemptAt, isNotNull);
      expect(byUuid['visit-b']!.lastError, contains('Masih ada kunjungan'));
      expect(byUuid['order-visit-a']!.status, 'pending');
    },
  );

  test(
    'penolakan kunjungan aktif dari server tidak menambah attempts',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeApi();
      final repo = SyncRepository(api, db, testOwner);
      await repo.enqueue(
        opType: 'visit_checkin',
        opUuid: 'visit-tunggu',
        payload: {'uuid': 'visit-tunggu', 'customer': 'CUST-1'},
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
              message: 'Masih ada kunjungan berstatus Checked In: SV-OLD.',
            ),
        ],
      );

      await repo.pushOutbox(maxRetries: 2);
      var entry = (await db.getOutboxEntries(owner: testOwner)).single;
      expect(entry.status, 'pending');
      expect(entry.attempts, 0);
      expect(entry.nextAttemptAt, isNotNull);

      await db.updateOutboxEntry(
        'visit-tunggu',
        nextAttemptAt: Value(
          DateTime.now().subtract(const Duration(seconds: 1)),
        ),
        owner: testOwner,
      );
      await repo.pushOutbox(maxRetries: 2);
      entry = (await db.getOutboxEntries(owner: testOwner)).single;
      expect(entry.status, 'pending');
      expect(entry.attempts, 0);
    },
  );

  test('absen pulang menunggu absen masuk dan urutannya terjaga', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final repo = SyncRepository(api, db, testOwner);
    await repo.enqueue(
      opType: 'attendance_checkin',
      opUuid: 'absen-masuk',
      payload: {'uuid': 'absen-masuk', 'device_time': '2027-01-01T08:00:00Z'},
    );
    var failCheckin = true;
    api.pushHandler = (ops) => SyncPushResult(
      total: ops.length,
      success: failCheckin ? 0 : ops.length,
      failed: failCheckin ? ops.length : 0,
      results: [
        for (final op in ops)
          SyncOperationResult(
            opUuid: op['op_uuid'] as String,
            type: op['type'] as String,
            status: failCheckin ? 'failed' : 'success',
            message: failCheckin ? 'Server sibuk' : null,
            data: const {'name': 'HR-ATT-1', 'log_type': 'IN'},
          ),
      ],
    );
    await repo.pushOutbox();
    await repo.enqueue(
      opType: 'attendance_checkout',
      opUuid: 'absen-pulang',
      payload: {'uuid': 'absen-pulang', 'device_time': '2027-01-01T17:00:00Z'},
    );

    final held = await repo.pushOutbox();
    expect(held.entriesProcessed, 0);
    var entries = await db.getOutboxEntries(owner: testOwner);
    var byUuid = {for (final e in entries) e.opUuid: e};
    expect(byUuid['absen-pulang']!.status, 'pending');
    expect(byUuid['absen-pulang']!.attempts, 0);
    expect(byUuid['absen-pulang']!.lastError, contains('Ditahan:'));

    failCheckin = false;
    await db.updateOutboxEntry(
      'absen-masuk',
      nextAttemptAt: Value(
        DateTime.now().subtract(const Duration(seconds: 1)),
      ),
      owner: testOwner,
    );
    await repo.pushOutbox();
    entries = await db.getOutboxEntries(owner: testOwner);
    byUuid = {for (final e in entries) e.opUuid: e};
    expect(byUuid['absen-masuk']!.status, 'synced');
    expect(byUuid['absen-pulang']!.status, 'synced');
    expect(
      api.pushCalls.last.map((op) => op['op_uuid']).toList(),
      ['absen-masuk', 'absen-pulang'],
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
