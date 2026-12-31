import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/auth/pkce.dart';
import 'package:sfa_mobile/core/config/app_config.dart';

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

ResponseBody _jsonBody(Map<String, dynamic> body, {int status = 200}) {
  return ResponseBody.fromString(
    jsonEncode(body),
    status,
    headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType],
    },
  );
}

Dio _dioWith(_FakeAdapter adapter) => Dio()..httpClientAdapter = adapter;

void main() {
  group('buildAuthorizationUri', () {
    test('memuat parameter PKCE S256 dan redirect URI', () {
      const pkce = PkcePair(
        verifier: 'verifier',
        challenge: 'challenge',
        state: 'state-1',
      );
      final uri = OAuthService().buildAuthorizationUri(
        serverUrl: 'https://erp.example.com/',
        pkce: pkce,
      );
      expect(uri.path, AppConfig.oauthAuthorizePath);
      expect(uri.queryParameters['client_id'], AppConfig.oauthClientId);
      expect(uri.queryParameters['response_type'], 'code');
      expect(uri.queryParameters['redirect_uri'], AppConfig.oauthRedirectUri);
      expect(uri.queryParameters['scope'], 'all');
      expect(uri.queryParameters['state'], 'state-1');
      expect(uri.queryParameters['code_challenge'], 'challenge');
      expect(uri.queryParameters['code_challenge_method'], 'S256');
    });
  });

  group('parseOAuthCallback', () {
    test('mengembalikan code ketika state cocok', () {
      final uri = Uri.parse(
        'sfa-mobile://oauth/callback?code=abc123&state=xyz',
      );
      final result = parseOAuthCallback(
        uri,
        redirectUri: AppConfig.oauthRedirectUri,
        expectedState: 'xyz',
      );
      expect(result.code, 'abc123');
    });

    test('menolak state yang tidak cocok', () {
      final uri = Uri.parse(
        'sfa-mobile://oauth/callback?code=abc123&state=bad',
      );
      expect(
        () => parseOAuthCallback(
          uri,
          redirectUri: AppConfig.oauthRedirectUri,
          expectedState: 'xyz',
        ),
        throwsA(isA<OAuthException>()),
      );
    });

    test('menerjemahkan error dari server', () {
      final uri = Uri.parse(
        'sfa-mobile://oauth/callback?error=access_denied&error_description=Ditolak%20pengguna&state=xyz',
      );
      expect(
        () => parseOAuthCallback(
          uri,
          redirectUri: AppConfig.oauthRedirectUri,
          expectedState: 'xyz',
        ),
        throwsA(
          isA<OAuthException>()
              .having((e) => e.code, 'code', 'access_denied')
              .having((e) => e.message, 'message', 'Ditolak pengguna'),
        ),
      );
    });

    test('menolak redirect URI lain', () {
      final uri = Uri.parse('https://evil.example/callback?code=abc&state=xyz');
      expect(
        () => parseOAuthCallback(
          uri,
          redirectUri: AppConfig.oauthRedirectUri,
          expectedState: 'xyz',
        ),
        throwsA(isA<OAuthException>()),
      );
    });
  });

  group('token endpoint', () {
    test('exchangeCode mengirim form PKCE dan memparsing token', () async {
      final adapter = _FakeAdapter(
        (options) async => _jsonBody({
          'access_token': 'at-1',
          'refresh_token': 'rt-1',
          'expires_in': 3600,
          'token_type': 'Bearer',
          'scope': 'all',
        }),
      );
      final service = OAuthService(dio: _dioWith(adapter));

      final tokens = await service.exchangeCode(
        serverUrl: 'https://erp.example.com/',
        code: 'code-9',
        codeVerifier: 'verifier-9',
      );

      expect(tokens.accessToken, 'at-1');
      expect(tokens.refreshToken, 'rt-1');
      expect(tokens.expiresIn, 3600);
      expect(adapter.requests, hasLength(1));
      final request = adapter.requests.single;
      expect(
        request.uri.toString(),
        'https://erp.example.com/api/method/frappe.integrations.oauth2.get_token',
      );
      expect(
        request.headers['content-type'],
        contains('application/x-www-form-urlencoded'),
      );
      final data = Map<String, dynamic>.from(request.data as Map);
      expect(data['grant_type'], 'authorization_code');
      expect(data['code'], 'code-9');
      expect(data['code_verifier'], 'verifier-9');
      expect(data['client_id'], AppConfig.oauthClientId);
      expect(data['redirect_uri'], AppConfig.oauthRedirectUri);
    });

    test('refresh mengirim grant_type refresh_token', () async {
      final adapter = _FakeAdapter(
        (options) async =>
            _jsonBody({'access_token': 'at-2', 'expires_in': 1800}),
      );
      final service = OAuthService(dio: _dioWith(adapter));

      final tokens = await service.refresh(
        serverUrl: 'https://erp.example.com',
        refreshToken: 'rt-1',
      );

      expect(tokens.accessToken, 'at-2');
      expect(tokens.refreshToken, isNull);
      final data = Map<String, dynamic>.from(
        adapter.requests.single.data as Map,
      );
      expect(data['grant_type'], 'refresh_token');
      expect(data['refresh_token'], 'rt-1');
      expect(data['client_id'], AppConfig.oauthClientId);
    });

    test('error OAuth diterjemahkan ke OAuthException', () async {
      final adapter = _FakeAdapter(
        (options) async => _jsonBody({
          'error': 'invalid_grant',
          'error_description': 'Kode otorisasi tidak valid',
        }, status: 400),
      );
      final service = OAuthService(dio: _dioWith(adapter));

      expect(
        () => service.exchangeCode(
          serverUrl: 'https://erp.example.com',
          code: 'bad',
          codeVerifier: 'verifier',
        ),
        throwsA(
          isA<OAuthException>()
              .having((e) => e.code, 'code', 'invalid_grant')
              .having(
                (e) => e.message,
                'message',
                'Kode otorisasi tidak valid',
              ),
        ),
      );
    });

    test('revoke bersifat best-effort saat server error', () async {
      final adapter = _FakeAdapter(
        (options) async => _jsonBody({'error': 'server_error'}, status: 500),
      );
      final service = OAuthService(dio: _dioWith(adapter));
      await service.revoke(serverUrl: 'https://erp.example.com', token: 'at-1');
      expect(adapter.requests, hasLength(1));
    });
  });

  group('normalizeServerUrl', () {
    test('menambah skema dan menghapus trailing slash', () {
      expect(normalizeServerUrl('erp.example.com/'), 'http://erp.example.com');
      expect(
        normalizeServerUrl(' https://erp.example.com/// '),
        'https://erp.example.com',
      );
      expect(normalizeServerUrl(''), '');
      expect(
        normalizeServerUrl('erp.example.com/', defaultScheme: 'https'),
        'https://erp.example.com',
      );
    });
  });

  group('validateServerUrl', () {
    test('mewajibkan HTTPS saat requireHttps aktif', () {
      expect(
        validateServerUrl('http://erp.example.com', requireHttps: true),
        'URL server wajib menggunakan HTTPS.',
      );
      expect(validateServerUrl('erp.example.com', requireHttps: true), isNull);
      expect(
        validateServerUrl('https://erp.example.com', requireHttps: true),
        isNull,
      );
    });

    test(
      'mengizinkan HTTP lokal pada mode debug dan menolak URL tidak valid',
      () {
        expect(
          validateServerUrl('http://10.0.2.2:8001', requireHttps: false),
          isNull,
        );
        expect(
          validateServerUrl('', requireHttps: false),
          'URL server tidak valid.',
        );
        expect(
          validateServerUrl('ftp://erp.example.com', requireHttps: false),
          'URL server tidak valid.',
        );
      },
    );
  });
}
