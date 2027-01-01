import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/db/owner_scope.dart';
import 'package:sfa_mobile/core/geo/location_service.dart';
import 'package:sfa_mobile/core/models/attendance.dart';
import 'package:sfa_mobile/core/models/outlet.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/models/today_route.dart';
import 'package:sfa_mobile/core/models/visit.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/features/attendance/attendance_repository.dart';
import 'package:sfa_mobile/features/outlets/outlet_repository.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';
import 'package:sfa_mobile/features/visits/visit_repository.dart';

import 'support/test_owner.dart';

const _networkError = ApiException(
  message: 'Tidak dapat terhubung ke server.',
  kind: ApiErrorKind.network,
);

class _FakeApi extends SfaApi {
  _FakeApi()
      : super(
          ApiClient(
            serverUrl: 'https://example.test',
            tokenReader: () async => null,
          ),
        );

  OutletDetail? outletDetailResult;
  ApiException? outletDetailError;
  TodayRoute? todayRouteResult;
  ApiException? todayRouteError;
  Visit? visitDetailResult;
  ApiException? visitDetailError;
  AttendanceStatus? attendanceStatusResult;
  ApiException? attendanceStatusError;
  List<AttendanceLog> attendanceHistoryResult = const [];
  ApiException? attendanceHistoryError;
  ApiException? attendanceCheckinError;
  ApiException? attendanceCheckoutError;
  ApiException? attendanceUploadError;
  String attendanceUploadUrl = '/private/files/attendance-selfie.jpg';
  Map<String, dynamic>? lastAttendancePayload;
  final List<String> uploadedFilenames = [];
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  final List<List<Map<String, dynamic>>> pushCalls = [];

  @override
  Future<OutletDetail> outletDetail(String customer) async {
    if (outletDetailError != null) throw outletDetailError!;
    return outletDetailResult!;
  }

  @override
  Future<TodayRoute> todayRoute() async {
    if (todayRouteError != null) throw todayRouteError!;
    return todayRouteResult!;
  }

  @override
  Future<Visit> visitDetail(String name) async {
    if (visitDetailError != null) throw visitDetailError!;
    return visitDetailResult!;
  }

  @override
  Future<AttendanceStatus> attendanceStatus() async {
    if (attendanceStatusError != null) throw attendanceStatusError!;
    return attendanceStatusResult ??
        const AttendanceStatus(clockedIn: false);
  }

  @override
  Future<String> uploadPrivateFile(
    Uint8List bytes, {
    required String filename,
  }) async {
    if (attendanceUploadError != null) throw attendanceUploadError!;
    uploadedFilenames.add(filename);
    return attendanceUploadUrl;
  }

  @override
  Future<AttendanceLog> attendanceCheckin(Map<String, dynamic> payload) async {
    lastAttendancePayload = payload;
    if (attendanceCheckinError != null) throw attendanceCheckinError!;
    return AttendanceLog(
      name: 'HR-ATT-0001',
      logType: 'IN',
      time: DateTime.parse(payload['device_time'] as String),
    );
  }

  @override
  Future<AttendanceLog> attendanceCheckout(
    Map<String, dynamic> payload,
  ) async {
    lastAttendancePayload = payload;
    if (attendanceCheckoutError != null) throw attendanceCheckoutError!;
    return AttendanceLog(
      name: 'HR-ATT-0002',
      logType: 'OUT',
      time: DateTime.parse(payload['device_time'] as String),
    );
  }

  @override
  Future<List<AttendanceLog>> attendanceHistory({int limit = 30}) async {
    if (attendanceHistoryError != null) throw attendanceHistoryError!;
    return attendanceHistoryResult;
  }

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

Map<String, dynamic> _visitData({
  required String name,
  required String uuid,
  String status = 'Checked In',
}) => {
      'name': name,
      'uuid': uuid,
      'customer': 'CUST-1',
      'customer_name': 'Toko Makmur',
      'status': status,
      'geo_status': 'Within Radius',
      'checkin_time': '2026-02-01T08:00:00Z',
    };

void main() {
  test('cache outlet detail, rute hari ini, dan detail kunjungan jatuh ke cache saat offline', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    const otherOwner = OwnerScope(
      server: 'https://example.test',
      user: 'other@example.test',
    );
    final outletRepo = OutletRepository(api, db, testOwner);
    final otherOutletRepo = OutletRepository(api, db, otherOwner);
    final visitRepo = VisitRepository(api, db, testOwner);

    api.outletDetailResult = const OutletDetail(
      outlet: Outlet(
        name: 'CUST-1',
        customerName: 'Toko Makmur',
        address: 'Jl. Melati 1',
        city: 'Bandung',
        latitude: -6.9,
        longitude: 107.6,
      ),
      address: OutletAddress(addressLine1: 'Jl. Melati 1', city: 'Bandung'),
      contact: OutletContact(fullName: 'Budi', mobileNo: '0812'),
    );
    final onlineOutlet = await outletRepo.getOutletDetail('CUST-1');
    expect(onlineOutlet.contact?.fullName, 'Budi');

    final now = DateTime.now();
    api.todayRouteResult = TodayRoute(
      routePlan: const RoutePlanHeader(name: 'RP-1', salesPerson: 'SP-1'),
      stops: const [
        RouteStop(
          name: 'RPS-1',
          customer: 'CUST-1',
          customerName: 'Toko Makmur',
          sequence: 1,
        ),
      ],
      date: now,
      fetchedAt: now,
    );
    final onlineRoute = await visitRepo.todayRoute();
    expect(onlineRoute.stops.single.customer, 'CUST-1');

    api.visitDetailResult = Visit.fromJson(
      _visitData(name: 'SV-0001', uuid: 'visit-uuid-1'),
    );
    final onlineVisit = await visitRepo.detail('SV-0001');
    expect(onlineVisit.customerName, 'Toko Makmur');

    api.outletDetailError = _networkError;
    api.todayRouteError = _networkError;
    api.visitDetailError = _networkError;

    final cachedOutlet = await outletRepo.getOutletDetail('CUST-1');
    expect(cachedOutlet.outlet.customerName, 'Toko Makmur');
    expect(cachedOutlet.address?.city, 'Bandung');
    expect(cachedOutlet.contact?.mobileNo, '0812');

    final cachedRoute = await visitRepo.todayRoute();
    expect(cachedRoute.hasPlan, isTrue);
    expect(cachedRoute.stops.single.name, 'RPS-1');

    final cachedVisit = await visitRepo.detail('SV-0001');
    expect(cachedVisit.uuid, 'visit-uuid-1');

    await expectLater(
      otherOutletRepo.getOutletDetail('CUST-1'),
      throwsA(isA<ApiException>()),
    );
    await expectLater(
      visitRepo.detail('SV-9999'),
      throwsA(isA<ApiException>()),
    );
  });

  test('push memetakan kunjungan lokal ke nama server sebelum order dan checkout', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    const localUuid = 'local-visit-uuid';

    await syncRepo.enqueue(
      opType: 'visit_checkin',
      opUuid: localUuid,
      payload: {
        'uuid': localUuid,
        'customer': 'CUST-1',
        'latitude': -6.9,
        'longitude': 107.6,
      },
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-uuid',
      payload: {
        'uuid': 'order-uuid',
        'customer': 'CUST-1',
        'store_visit': localUuid,
        'items': [
          {'item_code': 'A1', 'qty': 1, 'uom': 'Nos'},
        ],
      },
    );
    await syncRepo.enqueue(
      opType: 'visit_checkout',
      opUuid: 'checkout-uuid',
      payload: {
        'uuid': localUuid,
        'latitude': -6.9,
        'longitude': 107.6,
        'has_order': 1,
      },
    );
    await db.cacheVisits([
      Visit.fromJson(
        _visitData(name: localUuid, uuid: localUuid),
      ),
    ], owner: testOwner);

    api.pushHandler = (ops) {
      final results = <SyncOperationResult>[];
      for (final op in ops) {
        final opUuid = op['op_uuid'] as String;
        if (op['type'] == 'visit_checkin') {
          results.add(
            SyncOperationResult(
              opUuid: opUuid,
              type: 'visit_checkin',
              status: 'success',
              data: _visitData(name: 'SV-0001', uuid: localUuid),
            ),
          );
        } else if (op['type'] == 'visit_checkout') {
          results.add(
            SyncOperationResult(
              opUuid: opUuid,
              type: 'visit_checkout',
              status: 'success',
              data: _visitData(
                name: 'SV-0001',
                uuid: localUuid,
                status: 'Completed',
              ),
            ),
          );
        } else {
          results.add(
            SyncOperationResult(
              opUuid: opUuid,
              type: op['type'] as String,
              status: 'success',
              data: {
                'order': {
                  'name': 'SAL-ORD-0001',
                  'uuid': 'order-uuid',
                  'customer': 'CUST-1',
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
    };

    final report = await syncRepo.pushOutbox();
    expect(report.entriesProcessed, 3);
    expect(api.pushCalls, hasLength(2));

    final firstBatch = api.pushCalls.first;
    expect(firstBatch.map((e) => e['type']), ['visit_checkin']);
    final secondBatch = api.pushCalls.last;
    expect(
      secondBatch.map((e) => e['type']).toSet(),
      {'sales_order', 'visit_checkout'},
    );
    final orderOp = secondBatch.firstWhere((e) => e['type'] == 'sales_order');
    expect((orderOp['payload'] as Map)['store_visit'], 'SV-0001');
    final checkoutOp =
        secondBatch.firstWhere((e) => e['type'] == 'visit_checkout');
    expect((checkoutOp['payload'] as Map)['name'], 'SV-0001');
    expect((checkoutOp['payload'] as Map).containsKey('uuid'), isFalse);

    expect(await db.getCachedVisit(localUuid, owner: testOwner), isNull);
    expect(await db.getCachedVisit('SV-0001', owner: testOwner), isNotNull);
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.every((e) => e.status == 'synced'), isTrue);
  });

  test('order dan checkout menunggu bila check-in lokal belum tersinkron', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    const localUuid = 'local-visit-pending';

    await syncRepo.enqueue(
      opType: 'visit_checkin',
      opUuid: localUuid,
      payload: {'uuid': localUuid, 'customer': 'CUST-1'},
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-pending',
      payload: {
        'uuid': 'order-pending',
        'customer': 'CUST-1',
        'store_visit': localUuid,
        'items': const [],
      },
    );
    await db.cacheVisits([
      Visit.fromJson(_visitData(name: localUuid, uuid: localUuid)),
    ], owner: testOwner);

    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          failed: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: op['type'] as String,
                status: 'failed',
                message: 'Server sibuk',
              ),
          ],
        );

    await syncRepo.pushOutbox();
    expect(api.pushCalls, hasLength(1));
    expect(api.pushCalls.single.single['type'], 'visit_checkin');
    final entries = await db.getOutboxEntries(owner: testOwner);
    final order = entries.firstWhere((e) => e.opUuid == 'order-pending');
    expect(order.status, 'pending');
    expect(order.payloadJson, contains(localUuid));
  });

  test('absensi offline masuk antrean, status lokal terpasang, lalu tersinkron', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = AttendanceRepository(api, syncRepo, db, testOwner);
    final location = DeviceLocation(
      latitude: -6.9,
      longitude: 107.6,
      accuracy: 5,
      isMocked: false,
      timestamp: DateTime.utc(2026, 2, 1, 8),
    );

    api.attendanceStatusError = _networkError;
    api.attendanceUploadError = _networkError;
    api.attendanceCheckinError = _networkError;
    api.attendanceCheckoutError = _networkError;

    final initial = await repo.status();
    expect(initial.clockedIn, isFalse);

    final photo = Uint8List.fromList([1, 2, 3, 4]);
    final checkin = await repo.checkin(
      location,
      'device-1',
      photoBytes: photo,
    );
    expect(checkin.isIn, isTrue);
    final afterCheckin = await repo.status();
    expect(afterCheckin.clockedIn, isTrue);
    expect(afterCheckin.lastLog?.logType, 'IN');
    expect(afterCheckin.todayLogs, hasLength(1));

    final checkout = await repo.checkout(
      location.add(const Duration(hours: 2)),
      'device-1',
      photoBytes: Uint8List.fromList([5, 6, 7, 8]),
    );
    expect(checkout.isIn, isFalse);
    final afterCheckout = await repo.status();
    expect(afterCheckout.clockedIn, isFalse);
    expect(afterCheckout.lastLog?.logType, 'OUT');
    expect(afterCheckout.todayLogs, hasLength(2));

    final outbox = await db.getOutboxEntries(owner: testOwner);
    expect(outbox, hasLength(2));
    expect(outbox.map((e) => e.opType).toSet(), {
      'attendance_checkin',
      'attendance_checkout',
    });
    expect(outbox.every((e) => e.photoBytes != null), isTrue);
    expect(
      outbox.every(
        (e) =>
            e.attachmentName != null &&
            e.attachmentName!.startsWith('attendance_'),
      ),
      isTrue,
    );
    final payload = outbox
        .firstWhere((e) => e.opType == 'attendance_checkin')
        .payloadJson;
    expect(payload, contains('"uuid":"${checkin.name}"'));
    expect(payload, contains('"device_time":"2026-02-01T08:00:00.000Z"'));

    api.attendanceUploadError = null;
    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          success: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: op['type'] as String,
                status: 'success',
                data: {
                  'name': 'HR-ATT-${op['type']}',
                  'log_type': op['type'] == 'attendance_checkin' ? 'IN' : 'OUT',
                  'time': '2026-02-01T08:00:00Z',
                },
              ),
          ],
        );
    final report = await syncRepo.pushOutbox();
    expect(report.entriesProcessed, 2);
    final sent = api.pushCalls.single;
    expect(sent.map((e) => e['type']).toSet(), {
      'attendance_checkin',
      'attendance_checkout',
    });
    expect(
      sent.every(
        (e) =>
            e['owner_user'] == testOwner.user &&
            e['owner_server'] == testOwner.server,
      ),
      isTrue,
    );
    expect(
      (await db.getOutboxEntries(owner: testOwner)).every(
        (e) => e.status == 'synced',
      ),
      isTrue,
    );
  });

  test('absensi online mengunggah selfie privat lalu mengirim URL photo', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = AttendanceRepository(api, syncRepo, db, testOwner);
    final location = DeviceLocation(
      latitude: -6.9,
      longitude: 107.6,
      accuracy: 5,
      isMocked: false,
      timestamp: DateTime.utc(2026, 2, 1, 8),
    );

    final log = await repo.checkin(
      location,
      'device-1',
      photoBytes: Uint8List.fromList([1, 2, 3]),
    );
    expect(log.isIn, isTrue);
    expect(api.uploadedFilenames, hasLength(1));
    expect(api.uploadedFilenames.single, startsWith('attendance_attendance_checkin_'));
    expect(api.lastAttendancePayload?['photo'], api.attendanceUploadUrl);
    expect(await db.getOutboxEntries(owner: testOwner), isEmpty);
  });

  test('riwayat absensi memakai cache saat offline', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    final repo = AttendanceRepository(api, syncRepo, db, testOwner);
    api.attendanceHistoryResult = [
      AttendanceLog(
        name: 'HR-ATT-1',
        logType: 'IN',
        time: DateTime.utc(2026, 2, 1, 8),
        deviceId: 'device-1',
      ),
    ];
    expect(await repo.history(), hasLength(1));

    api.attendanceHistoryError = _networkError;
    final cached = await repo.history();
    expect(cached.single.name, 'HR-ATT-1');
  });

  test('konflik check-in yang diresolusi ke data server memetakan ulang order lokal', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final syncRepo = SyncRepository(api, db, testOwner);
    const localUuid = 'local-visit-conflict';

    await syncRepo.enqueue(
      opType: 'visit_checkin',
      opUuid: localUuid,
      payload: {'uuid': localUuid, 'customer': 'CUST-1'},
    );
    await syncRepo.enqueue(
      opType: 'sales_order',
      opUuid: 'order-conflict',
      payload: {
        'uuid': 'order-conflict',
        'customer': 'CUST-1',
        'store_visit': localUuid,
        'items': const [],
      },
    );
    await db.cacheVisits([
      Visit.fromJson(_visitData(name: localUuid, uuid: localUuid)),
    ], owner: testOwner);

    api.pushHandler = (ops) => SyncPushResult(
          total: ops.length,
          conflict: ops.length,
          results: [
            for (final op in ops)
              SyncOperationResult(
                opUuid: op['op_uuid'] as String,
                type: op['type'] as String,
                status: 'conflict',
                message: 'Payload berbeda',
                data: _visitData(name: 'SV-0009', uuid: localUuid),
              ),
          ],
        );
    await syncRepo.pushOutbox();
    expect(api.pushCalls, hasLength(1));

    await syncRepo.resolveConflictWithServer(localUuid);
    final entries = await db.getOutboxEntries(owner: testOwner);
    final visit = entries.firstWhere((e) => e.opUuid == localUuid);
    expect(visit.status, 'synced');
    expect(visit.serverName, 'SV-0009');
    final order = entries.firstWhere((e) => e.opUuid == 'order-conflict');
    expect(order.payloadJson, contains('"store_visit":"SV-0009"'));
    expect(await db.getCachedVisit(localUuid, owner: testOwner), isNull);
  });
}

extension on DeviceLocation {
  DeviceLocation add(Duration duration) => DeviceLocation(
        latitude: latitude,
        longitude: longitude,
        accuracy: accuracy,
        isMocked: isMocked,
        timestamp: timestamp.add(duration),
      );
}
