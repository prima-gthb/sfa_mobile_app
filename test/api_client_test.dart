import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';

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

class _StreamingAdapter implements HttpClientAdapter {
  _StreamingAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options, int bodyBytes)
  handler;
  final List<RequestOptions> requests = [];
  final List<int> bodySizes = [];
  final List<List<int>> bodies = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final body = <int>[];
    if (requestStream != null) {
      await for (final chunk in requestStream) {
        body.addAll(chunk);
      }
    }
    bodySizes.add(body.length);
    bodies.add(body);
    return handler(options, body.length);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _jsonBody(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

ApiClient _client(_FakeAdapter adapter, {
  String? token,
  Future<bool> Function()? refresher,
  void Function()? onUnauthorized,
}) {
  final dio = Dio()..httpClientAdapter = adapter;
  return ApiClient(
    serverUrl: 'https://erp.example.com',
    tokenReader: () async => token,
    tokenRefresher: refresher,
    onUnauthorized: onUnauthorized,
    dio: dio,
  );
}

void main() {
  test('getData mengirim Bearer token dan membuka envelope data', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({
        'status': 'success',
        'message': 'ok',
        'data': {'user': 'sales@example.com'},
      }, status: 200),
    );
    final client = _client(adapter, token: 'token-abc');

    final result = await client.getData('auth.me');

    expect(result, {'user': 'sales@example.com'});
    expect(
      adapter.requests.single.uri.toString(),
      'https://erp.example.com/api/method/sfa_mobile.api.v1.auth.me',
    );
    expect(adapter.requests.single.headers['Authorization'], 'Bearer token-abc');
  });

  test('getData membuka wrapper message Frappe', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({
        'message': {
          'status': 'success',
          'data': [
            {'name': 'Toko Demo SFA 1'},
          ],
          'message': null,
        },
      }),
    );
    final client = _client(adapter);

    final result = await client.getData('outlet.list_outlets');

    expect(result, [
      {'name': 'Toko Demo SFA 1'},
    ]);
  });

  test('envelope conflict di dalam wrapper message Frappe', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({
        'message': {
          'status': 'conflict',
          'data': {'conflict': true},
          'message': 'Payload berbeda',
        },
      }),
    );
    final client = _client(adapter);

    final envelope = await client.getEnvelope('canvass.session_open');

    expect(envelope.isConflict, isTrue);
    expect(envelope.data, {'conflict': true});
    expect(envelope.message, 'Payload berbeda');
  });

  test('getData membuang query null', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({'status': 'success', 'data': []}),
    );
    final client = _client(adapter);
    await client.getData('outlet.list_outlets', query: {'search': null, 'limit': 5});
    expect(adapter.requests.single.queryParameters, {'limit': 5});
  });

  test('error Frappe 403 dipetakan ke ApiException forbidden', () async {
    final serverMessages = jsonEncode([
      jsonEncode({'message': 'Tidak diizinkan melihat outlet ini.'}),
    ]);
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({
        'exc_type': 'PermissionError',
        '_server_messages': serverMessages,
      }, status: 403),
    );
    final client = _client(adapter);

    try {
      await client.getData('outlet.outlet_detail');
      fail('Seharusnya melempar ApiException');
    } on ApiException catch (e) {
      expect(e.kind, ApiErrorKind.forbidden);
      expect(e.statusCode, 403);
      expect(e.message, 'Tidak diizinkan melihat outlet ini.');
    }
  });

  test('401 memicu refresh token lalu mengulang permintaan', () async {
    var callCount = 0;
    final adapter = _FakeAdapter((options) async {
      callCount += 1;
      if (callCount == 1) {
        return _jsonBody({'exc_type': 'AuthenticationError'}, status: 401);
      }
      return _jsonBody({'status': 'success', 'data': {'ok': true}});
    });
    var currentToken = 'expired-token';
    var refreshCalls = 0;
    final dio = Dio()..httpClientAdapter = adapter;
    final client = ApiClient(
      serverUrl: 'https://erp.example.com',
      tokenReader: () async => currentToken,
      tokenRefresher: () async {
        refreshCalls += 1;
        currentToken = 'fresh-token';
        return true;
      },
      onUnauthorized: () => fail('onUnauthorized tidak boleh dipanggil'),
      dio: dio,
    );

    final result = await client.getData('auth.me');

    expect(result, {'ok': true});
    expect(refreshCalls, 1);
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.first.headers['Authorization'], 'Bearer expired-token');
    expect(adapter.requests.last.headers['Authorization'], 'Bearer fresh-token');
  });

  test('401 tanpa refresh sukses memanggil onUnauthorized', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({'exc_type': 'AuthenticationError'}, status: 401),
    );
    var unauthorizedCalls = 0;
    final client = _client(
      adapter,
      token: 'token',
      refresher: () async => false,
      onUnauthorized: () => unauthorizedCalls += 1,
    );
    await expectLater(
      client.getData('auth.me'),
      throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.unauthorized)),
    );
    expect(unauthorizedCalls, 1);
  });

  test('uploadFile mengembalikan file_url', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({
        'message': {'file_url': '/private/files/selfie.jpg'},
      }),
    );
    final client = _client(adapter, token: 'token');
    final url = await client.uploadFile(
      Uint8List.fromList([1, 2, 3]),
      filename: 'selfie.jpg',
    );
    expect(url, '/private/files/selfie.jpg');
    expect(adapter.requests.single.uri.path, '/api/method/upload_file');
  });

  test('SfaApi.createOrderDraft mempertahankan status conflict dari envelope', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({
        'status': 'conflict',
        'message': 'Payload berbeda',
        'data': {
          'order': {'name': 'SAL-ORD-0009', 'customer': 'CUST-1', 'docstatus': 0},
          'conflict': true,
          'reason': 'Payload berbeda',
        },
      }),
    );
    final api = SfaApi(_client(adapter, token: 'token'));
    final result = await api.createOrderDraft({
      'uuid': 'u-1',
      'customer': 'CUST-1',
      'items': [
        {'item_code': 'A1', 'qty': 1, 'uom': 'Nos'},
      ],
    });
    expect(result.isConflict, isTrue);
    expect(result.result?.order.name, 'SAL-ORD-0009');
    expect(result.message, 'Payload berbeda');
    expect(
      adapter.requests.single.uri.path,
      '/api/method/sfa_mobile.api.v1.order.create_draft',
    );
  });

  test('SfaApi.syncPush mengirim operations dan memparsing ringkasan', () async {
    final adapter = _FakeAdapter(
      (options) async => _jsonBody({
        'status': 'success',
        'data': {
          'results': [
            {'op_uuid': 'op-1', 'type': 'sales_order', 'status': 'success', 'data': {}},
          ],
          'summary': {'total': 1, 'success': 1, 'exists': 0, 'conflict': 0, 'failed': 0},
        },
      }),
    );
    final api = SfaApi(_client(adapter, token: 'token'));
    final result = await api.syncPush([
      {
        'op_uuid': 'op-1',
        'type': 'sales_order',
        'payload': {'uuid': 'op-1'},
      },
    ], syncUuid: 'sync-1');
    expect(result.total, 1);
    expect(result.succeeded, 1);
    expect(result.results.single.opUuid, 'op-1');
    final body = Map<String, dynamic>.from(adapter.requests.single.data as Map);
    expect(body['sync_uuid'], 'sync-1');
    expect((body['operations'] as List).length, 1);
  });

  test('koneksi gagal dipetakan ke ApiErrorKind.network', () {
    final adapter = _FakeAdapter((options) async {
      throw DioException(
        requestOptions: options,
        type: DioExceptionType.connectionError,
      );
    });
    final client = _client(adapter);
    expectLater(
      client.getData('auth.me'),
      throwsA(isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.network)),
    );
  });

  test('401 memakai token lama yang sudah diperbarui diulang tanpa refresh', () async {
    var currentToken = 'old-token';
    var callCount = 0;
    final adapter = _FakeAdapter((options) async {
      callCount += 1;
      if (callCount == 1) {
        currentToken = 'new-token';
        return _jsonBody({'exc_type': 'AuthenticationError'}, status: 401);
      }
      return _jsonBody({'status': 'success', 'data': {'ok': true}});
    });
    var refreshCalls = 0;
    final dio = Dio()..httpClientAdapter = adapter;
    final client = ApiClient(
      serverUrl: 'https://erp.example.com',
      tokenReader: () async => currentToken,
      tokenRefresher: () async {
        refreshCalls += 1;
        return true;
      },
      onUnauthorized: () => fail('onUnauthorized tidak boleh dipanggil'),
      dio: dio,
    );

    final result = await client.getData('auth.me');

    expect(result, {'ok': true});
    expect(refreshCalls, 0);
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.first.headers['Authorization'], 'Bearer old-token');
    expect(adapter.requests.last.headers['Authorization'], 'Bearer new-token');
  });

  test('kegagalan jaringan saat refresh tidak memicu logout', () async {
    final adapter = _FakeAdapter(
      (options) async =>
          _jsonBody({'exc_type': 'AuthenticationError'}, status: 401),
    );
    var unauthorizedCalls = 0;
    final client = _client(
      adapter,
      token: 'token',
      refresher: () async {
        throw const OAuthException(
          'Tidak dapat terhubung ke server.',
          isNetwork: true,
        );
      },
      onUnauthorized: () => unauthorizedCalls += 1,
    );

    await expectLater(
      client.getData('auth.me'),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.unauthorized),
      ),
    );
    expect(unauthorizedCalls, 0);
    expect(adapter.requests, hasLength(1));
  });

  test('retry setelah refresh gagal dengan 500 tidak memicu logout', () async {
    var callCount = 0;
    final adapter = _FakeAdapter((options) async {
      callCount += 1;
      if (callCount == 1) {
        return _jsonBody({'exc_type': 'AuthenticationError'}, status: 401);
      }
      return _jsonBody({'exc_type': 'ServerError'}, status: 500);
    });
    var unauthorizedCalls = 0;
    final client = _client(
      adapter,
      token: 'token',
      refresher: () async => true,
      onUnauthorized: () => unauthorizedCalls += 1,
    );

    await expectLater(
      client.getData('auth.me'),
      throwsA(
        isA<ApiException>().having((e) => e.kind, 'kind', ApiErrorKind.server),
      ),
    );
    expect(unauthorizedCalls, 0);
    expect(adapter.requests, hasLength(2));
  });

  test('upload FormData diulang setelah refresh dengan clone', () async {
    var callCount = 0;
    final adapter = _StreamingAdapter((options, bodyBytes) async {
      callCount += 1;
      if (callCount == 1) {
        return _jsonBody({'exc_type': 'AuthenticationError'}, status: 401);
      }
      return _jsonBody({
        'message': {'file_url': '/private/files/selfie.jpg'},
      });
    });
    var refreshCalls = 0;
    final dio = Dio()..httpClientAdapter = adapter;
    final client = ApiClient(
      serverUrl: 'https://erp.example.com',
      tokenReader: () async => 'token',
      tokenRefresher: () async {
        refreshCalls += 1;
        return true;
      },
      onUnauthorized: () => fail('onUnauthorized tidak boleh dipanggil'),
      dio: dio,
    );

    final url = await client.uploadFile(
      Uint8List.fromList([1, 2, 3, 4]),
      filename: 'selfie.jpg',
    );

    expect(url, '/private/files/selfie.jpg');
    expect(refreshCalls, 1);
    expect(adapter.requests, hasLength(2));
    expect(adapter.requests.first.data, isA<FormData>());
    expect(adapter.requests.last.data, isA<FormData>());
    expect(
      identical(adapter.requests.first.data, adapter.requests.last.data),
      isFalse,
    );
    expect(adapter.bodySizes.every((size) => size > 0), isTrue);
    for (final body in adapter.bodies) {
      final text = utf8.decode(body, allowMalformed: true);
      expect(
        RegExp(r'name="is_private"\r\n\r\n1\r\n').hasMatch(text),
        isTrue,
        reason: 'setiap percobaan unggah harus mengirim is_private=1',
      );
    }
  });

  test('uploadFile mengirim multipart file privat secara default', () async {
    final adapter = _StreamingAdapter(
      (options, bodyBytes) async => _jsonBody({
        'message': {'file_url': '/private/files/selfie.jpg'},
      }),
    );
    final client = ApiClient(
      serverUrl: 'https://erp.example.com',
      tokenReader: () async => 'token',
      dio: Dio()..httpClientAdapter = adapter,
    );

    final url = await client.uploadFile(
      Uint8List.fromList([9, 8, 7, 6]),
      filename: 'selfie.jpg',
    );

    expect(url, '/private/files/selfie.jpg');
    final text = utf8.decode(adapter.bodies.single, allowMalformed: true);
    expect(
      RegExp(r'name="is_private"\r\n\r\n1\r\n').hasMatch(text),
      isTrue,
    );
    expect(text, contains('filename="selfie.jpg"'));
    expect(
      adapter.requests.single.uri.path,
      '/api/method/upload_file',
    );
  });
}
