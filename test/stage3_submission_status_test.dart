import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/submission.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/outlets/outlet_providers.dart';
import 'package:sfa_mobile/features/outlets/outlet_repository.dart';
import 'package:sfa_mobile/features/outlets/submission_status_screen.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';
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
  ApiException? listError;
  String uploadUrl = '/private/files/submission.jpg';
  List<String> uploadedFilenames = [];
  List<SubmissionItem> requestItems = const [];
  List<SubmissionItem> geoItems = const [];
  Map<String, dynamic>? lastRequestPayload;
  Map<String, dynamic>? lastGeoPayload;
  List<Map<String, dynamic>>? lastPushOperations;
  SyncPushResult Function(List<Map<String, dynamic>> operations)? pushHandler;
  final List<Map<String, dynamic>> logs = [];

  @override
  Future<String> uploadPrivateFile(
    Uint8List bytes, {
    required String filename,
  }) async {
    uploadedFilenames.add(filename);
    if (uploadError != null) throw uploadError!;
    return uploadUrl;
  }

  @override
  Future<Map<String, dynamic>> createOutletRequest(
    Map<String, dynamic> payload,
  ) async {
    lastRequestPayload = payload;
    return {'name': 'NOO-ONLINE-1', ...payload};
  }

  @override
  Future<Map<String, dynamic>> createGeoTag(
    Map<String, dynamic> payload,
  ) async {
    lastGeoPayload = payload;
    return {'name': 'GTR-ONLINE-1', ...payload};
  }

  @override
  Future<List<SubmissionItem>> outletRequestList({
    String? status,
    int limit = 50,
  }) async {
    if (listError != null) throw listError!;
    return requestItems;
  }

  @override
  Future<List<SubmissionItem>> geoTagList({
    String? status,
    int limit = 50,
  }) async {
    if (listError != null) throw listError!;
    return geoItems;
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

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.requests);

  final List<RequestOptions> requests;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final data = options.uri.path.endsWith('outlet.request_list')
        ? [
            {
              'name': 'NOO-1',
              'prospect_name': 'Toko Satu',
              'status': 'Approved',
              'review_notes': 'OK',
            },
          ]
        : [
            {
              'name': 'GTR-1',
              'customer': 'CUST-1',
              'customer_name': 'Toko Dua',
              'status': 'Rejected',
              'review_notes': 'Jauh',
            },
          ];
    return ResponseBody.fromString(
      jsonEncode({'status': 'success', 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

SyncPushResult _successFor(List<Map<String, dynamic>> ops, String name) =>
    SyncPushResult(
      total: ops.length,
      success: ops.length,
      results: [
        for (final op in ops)
          SyncOperationResult(
            opUuid: op['op_uuid'] as String,
            type: op['type'] as String,
            status: 'success',
            data: {'name': name, 'uuid': op['op_uuid']},
          ),
      ],
    );

void main() {
  test('SubmissionItem memetakan NOO dan geo-tag beserta catatan review', () {
    final noo = SubmissionItem.fromOutletRequestJson({
      'name': 'NOO-0001',
      'uuid': 'uid-1',
      'prospect_name': 'Toko Baru',
      'address_line1': 'Jl. Melati 1',
      'city': 'Makassar',
      'status': 'Rejected',
      'review_notes': 'Data belum lengkap',
      'reviewed_by': 'manager@example.com',
      'reviewed_at': '2027-01-02 09:00:00',
    });
    expect(noo.kind, SubmissionKind.outletRequest);
    expect(noo.title, 'Toko Baru');
    expect(noo.subtitle, 'Jl. Melati 1, Makassar');
    expect(noo.status, 'Rejected');
    expect(noo.reviewNotes, 'Data belum lengkap');
    expect(noo.reviewedBy, 'manager@example.com');
    expect(noo.reviewedAt, isNotNull);

    final geo = SubmissionItem.fromGeoTagJson({
      'name': 'GTR-0001',
      'customer': 'CUST-1',
      'customer_name': 'Toko Dua',
      'latitude': -5.14,
      'longitude': 119.43,
      'request_type': 'Update',
      'status': 'Approved',
      'review_notes': 'Sesuai',
    });
    expect(geo.kind, SubmissionKind.geoTags);
    expect(geo.title, 'Toko Dua');
    expect(geo.subtitle, contains('-5.140000'));
    expect(geo.status, 'Approved');

    final roundtrip = SubmissionItem.fromJson(noo.toJson());
    expect(roundtrip.title, noo.title);
    expect(roundtrip.reviewNotes, noo.reviewNotes);
  });

  test('SfaApi memanggil request_list dan geo_tag_list dengan query', () async {
    final requests = <RequestOptions>[];
    final api = SfaApi(
      ApiClient(
        serverUrl: 'https://erp.example.com',
        tokenReader: () async => 'token',
        dio: Dio()..httpClientAdapter = _FakeAdapter(requests),
      ),
    );
    final noo = await api.outletRequestList(status: 'Pending', limit: 20);
    expect(noo.single.name, 'NOO-1');
    expect(noo.single.status, 'Approved');
    final geo = await api.geoTagList(status: 'Rejected', limit: 10);
    expect(geo.single.title, 'Toko Dua');
    expect(requests[0].uri.path, contains('outlet.request_list'));
    expect(requests[0].uri.queryParameters['status'], 'Pending');
    expect(requests[0].uri.queryParameters['limit'], '20');
    expect(requests[1].uri.path, contains('outlet.geo_tag_list'));
    expect(requests[1].uri.queryParameters['status'], 'Rejected');
    expect(requests[1].uri.queryParameters['limit'], '10');
  });

  test('requestList memakai cache saat offline', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeSfaApi()
      ..requestItems = [
        SubmissionItem.fromOutletRequestJson({
          'name': 'NOO-9',
          'prospect_name': 'Toko Cache',
          'status': 'Pending',
        }),
      ];
    final repo = OutletRepository(api, db, testOwner);
    final online = await repo.requestList();
    expect(online.single.title, 'Toko Cache');

    api.listError = _networkError;
    final cached = await repo.requestList();
    expect(cached.single.name, 'NOO-9');
    expect(cached.single.status, 'Pending');
  });

  test('NOO dan geo-tag offline masuk antrean membawa photoBytes lalu sync', () async {
    for (final isNoo in [true, false]) {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSfaApi()..uploadError = _networkError;
      final syncRepo = SyncRepository(api, db, testOwner);
      final repo = OutletRepository(api, db, testOwner, syncRepo);
      final bytes = Uint8List.fromList([1, 2, 3, 4]);
      final uuid = isNoo ? 'noo-offline-1' : 'geo-offline-1';
      final payload = isNoo
          ? {
              'uuid': uuid,
              'prospect_name': 'Toko Offline',
              'address_line1': 'Jl. Offline 1',
              'territory': 'A',
              'latitude': -5.14,
              'longitude': 119.43,
            }
          : {
              'uuid': uuid,
              'customer': 'CUST-1',
              'latitude': -5.14,
              'longitude': 119.43,
            };
      final result = isNoo
          ? await repo.createRequest(
              payload,
              photoBytes: bytes,
              attachmentName: 'noo_$uuid.jpg',
            )
          : await repo.createGeoTag(
              payload,
              photoBytes: bytes,
              attachmentName: 'geotag_$uuid.jpg',
            );
      expect(result['queued'], isTrue);
      final entries = await db.getOutboxEntries(owner: testOwner);
      expect(entries, hasLength(1));
      expect(entries.single.opType, isNoo ? 'outlet_request' : 'geo_tag');
      expect(entries.single.photoBytes, bytes);
      expect(
        entries.single.attachmentName,
        isNoo ? 'noo_$uuid.jpg' : 'geotag_$uuid.jpg',
      );

      api.uploadError = null;
      api.pushHandler = (ops) => _successFor(ops, isNoo ? 'NOO-SERVER' : 'GTR-SERVER');
      await db.updateOutboxEntry(
        entries.single.opUuid,
        nextAttemptAt: const Value(null),
        owner: testOwner,
      );
      final report = await syncRepo.pushOutbox();
      expect(report.entriesProcessed, 1);
      final op = api.lastPushOperations!.single;
      final sent = op['payload'] as Map<String, dynamic>;
      expect(sent['photo'], api.uploadUrl);
      expect(op['type'], isNoo ? 'outlet_request' : 'geo_tag');
      final after = await db.getOutboxEntries(owner: testOwner);
      expect(after.single.status, 'synced');
      expect(after.single.serverName, isNoo ? 'NOO-SERVER' : 'GTR-SERVER');
    }
  });

  testWidgets(
    'SubmissionStatusScreen menampilkan status, catatan review, dan antrean lokal 320 dp',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      await db.enqueueOutbox(
        owner: testOwner,
        opUuid: 'noo-local-1',
        opType: 'outlet_request',
        payloadJson: jsonEncode({
          'uuid': 'noo-local-1',
          'prospect_name': 'Toko Offline',
          'address_line1': 'Jl. Offline 1',
          'city': 'Makassar',
        }),
      );
      await db.enqueueOutbox(
        owner: testOwner,
        opUuid: 'geo-local-1',
        opType: 'geo_tag',
        payloadJson: jsonEncode({
          'uuid': 'geo-local-1',
          'customer': 'CUST-OFFLINE',
          'request_type': 'Update',
          'latitude': -5.14,
          'longitude': 119.43,
        }),
      );
      final entries = await db.getOutboxEntries(owner: testOwner);

      await tester.binding.setSurfaceSize(const Size(320, 640));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            outletRequestsProvider.overrideWith(
              (ref) async => [
                SubmissionItem.fromOutletRequestJson({
                  'name': 'NOO-SERVER-1',
                  'prospect_name': 'Toko Server',
                  'address_line1': 'Jl. Server 1',
                  'status': 'Approved',
                  'review_notes': 'Lengkap',
                  'reviewed_by': 'manager@example.com',
                  'reviewed_at': '2027-01-02 09:00:00',
                }),
              ],
            ),
            geoTagRequestsProvider.overrideWith(
              (ref) async => [
                SubmissionItem.fromGeoTagJson({
                  'name': 'GTR-SERVER-1',
                  'customer': 'CUST-1',
                  'customer_name': 'Toko Geo Server',
                  'latitude': -5.14,
                  'longitude': 119.43,
                  'request_type': 'Update',
                  'status': 'Rejected',
                  'review_notes': 'Koordinat terlalu jauh',
                }),
              ],
            ),
            syncOutboxProvider.overrideWith((ref) async => entries),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.5),
              ),
              child: child!,
            ),
            home: const SubmissionStatusScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pengajuan Saya'), findsOneWidget);
      expect(find.text('NOO'), findsOneWidget);
      expect(find.text('Geo Tag'), findsOneWidget);
      expect(find.text('Antrean Offline'), findsOneWidget);
      expect(find.text('Toko Offline'), findsOneWidget);
      expect(find.text('Menunggu sinkron'), findsOneWidget);
      expect(find.text('Toko Server'), findsOneWidget);
      expect(find.text('Approved'), findsOneWidget);
      expect(find.text('Catatan review: Lengkap'), findsOneWidget);

      await tester.tap(find.text('Geo Tag'));
      await tester.pumpAndSettle();
      expect(find.text('CUST-OFFLINE'), findsOneWidget);
      expect(find.text('Toko Geo Server'), findsOneWidget);
      expect(find.text('Rejected'), findsOneWidget);
      expect(find.text('Catatan review: Koordinat terlalu jauh'), findsOneWidget);
      expect(find.text('Menunggu sinkron'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
