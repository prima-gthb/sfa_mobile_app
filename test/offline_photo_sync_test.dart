import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';
import 'support/test_owner.dart';

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;
  final List<RequestOptions> requests = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) {
    requests.add(options);
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Map<String, dynamic> body) {
  return ResponseBody.fromString(
    jsonEncode(body),
    200,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

void main() {
  test('antrean check-in offline mengunggah foto lalu push dan menyimpan visit', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final adapter = _FakeAdapter((options) async {
      final path = options.uri.path;
      if (path == '/api/method/upload_file') {
        return _jsonBody({
          'message': {'file_url': '/private/files/offline-selfie.jpg'},
        });
      }
      if (path.endsWith('sync.push')) {
        return _jsonBody({
          'status': 'success',
          'data': {
            'results': [
              {
                'op_uuid': 'visit-op-1',
                'type': 'visit_checkin',
                'status': 'success',
                'data': {
                  'name': 'SV-0001',
                  'uuid': 'visit-op-1',
                  'customer': 'CUST-1',
                  'customer_name': 'Toko Makmur',
                  'status': 'Checked In',
                  'custom_sfa_sales_person': 'SP-1',
                },
              },
            ],
            'summary': {
              'total': 1,
              'success': 1,
              'exists': 0,
              'conflict': 0,
              'failed': 0,
            },
          },
        });
      }
      if (path.endsWith('sync.log')) {
        return _jsonBody({'status': 'success', 'data': {}});
      }
      return _jsonBody({'status': 'success', 'data': {}});
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final api = SfaApi(
      ApiClient(
        serverUrl: 'https://erp.test',
        tokenReader: () async => 'token',
        dio: dio,
      ),
    );
    final syncRepo = SyncRepository(api, db, testOwner);

    final enqueued = await syncRepo.enqueue(
      opType: 'visit_checkin',
      payload: {
        'uuid': 'visit-op-1',
        'customer': 'CUST-1',
        'latitude': -5.14,
        'longitude': 119.43,
        'accuracy': 6,
        'checkin_device_time': '2026-02-01T08:00:00Z',
        'is_mock_location': 0,
        'gps_status': 'On',
        'device_id': 'dev-1',
        'app_version': '1.0.0',
      },
      opUuid: 'visit-op-1',
      photoBytes: Uint8List.fromList([1, 2, 3, 4]),
      attachmentName: 'checkin_visit-op-1.jpg',
    );
    expect(enqueued, isTrue);

    final report = await syncRepo.pushOutbox(
      maxRetries: 3,
      deviceId: 'dev-1',
      appVersion: '1.0.0',
    );
    expect(report.networkError, isNull);
    expect(report.result?.succeeded, 1);
    expect(report.result?.results.single.status, 'success');

    final uploadRequest = adapter.requests
        .firstWhere((r) => r.uri.path == '/api/method/upload_file');
    expect(uploadRequest.method, 'POST');
    final pushRequest = adapter.requests
        .firstWhere((r) => r.uri.path.endsWith('sync.push'));
    final body = Map<String, dynamic>.from(pushRequest.data as Map);
    final operations = body['operations'] as List;
    final op = Map<String, dynamic>.from(operations.single as Map);
    final payload = Map<String, dynamic>.from(op['payload'] as Map);
    expect(payload['photo'], '/private/files/offline-selfie.jpg');
    expect(op['type'], 'visit_checkin');

    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries.single.status, 'synced');
    expect(entries.single.serverName, 'SV-0001');
    expect(entries.single.uploadedPhotoUrl, '/private/files/offline-selfie.jpg');

    final cachedVisits = await db.getCachedVisits(owner: testOwner);
    expect(cachedVisits.single.name, 'SV-0001');
    expect(cachedVisits.single.status, 'Checked In');

    final logRequest = adapter.requests
        .firstWhere((r) => r.uri.path.endsWith('sync.log'));
    final logBody = Map<String, dynamic>.from(logRequest.data as Map);
    expect(logBody['status'], 'Success');
    expect(logBody['success_records'], 1);
    expect(adapter.requests.length, 3);
  });

  test('foto yang sudah terunggah tidak diunggah ulang saat push', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final adapter = _FakeAdapter((options) async {
      if (options.uri.path.endsWith('sync.push')) {
        return _jsonBody({
          'status': 'success',
          'data': {
            'results': [
              {
                'op_uuid': 'visit-op-2',
                'type': 'visit_checkout',
                'status': 'success',
                'data': {
                  'name': 'SV-0002',
                  'status': 'Completed',
                  'customer': 'CUST-1',
                },
              },
            ],
            'summary': {
              'total': 1,
              'success': 1,
              'exists': 0,
              'conflict': 0,
              'failed': 0,
            },
          },
        });
      }
      return _jsonBody({'status': 'success', 'data': {}});
    });
    final dio = Dio()..httpClientAdapter = adapter;
    final api = SfaApi(
      ApiClient(
        serverUrl: 'https://erp.test',
        tokenReader: () async => 'token',
        dio: dio,
      ),
    );
    final syncRepo = SyncRepository(api, db, testOwner);
    await db.enqueueOutbox(
      opUuid: 'visit-op-2',
      opType: 'visit_checkout',
      payloadJson: jsonEncode({
        'name': 'SV-0002',
        'latitude': -5.14,
        'longitude': 119.43,
        'photo': '/private/files/already.jpg',
      }),
      photoBytes: Uint8List.fromList([9]),
      attachmentName: 'checkout.jpg', owner: testOwner, );
    await db.updateOutboxEntry(
      'visit-op-2',
      uploadedPhotoUrl: const Value<String>('/private/files/already.jpg'), owner: testOwner, );
    // Simulasikan sudah pernah upload sebelumnya.
    final report = await syncRepo.pushOutbox();
    expect(report.result?.succeeded, 1);
    expect(
      adapter.requests.where((r) => r.uri.path == '/api/method/upload_file'),
      isEmpty,
    );
  });
}
