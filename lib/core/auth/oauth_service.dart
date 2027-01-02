import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;

import '../config/app_config.dart';
import '../network/api_exception.dart';
import '../utils/json_utils.dart';
import 'pkce.dart';

class OAuthTokens {
  const OAuthTokens({
    required this.accessToken,
    this.refreshToken,
    this.expiresIn,
    this.scope,
    this.tokenType = 'Bearer',
  });

  final String accessToken;
  final String? refreshToken;
  final int? expiresIn;
  final String? scope;
  final String tokenType;

  DateTime? expiresAt(DateTime now) =>
      expiresIn == null ? null : now.add(Duration(seconds: expiresIn!));

  factory OAuthTokens.fromJson(Map<String, dynamic> json) => OAuthTokens(
    accessToken: asString(json['access_token']) ?? '',
    refreshToken: asString(json['refresh_token']),
    expiresIn: asInt(json['expires_in']),
    scope: asString(json['scope']),
    tokenType: asString(json['token_type']) ?? 'Bearer',
  );
}

class OAuthException implements Exception {
  const OAuthException(
    this.message, {
    this.code,
    this.statusCode,
    this.isNetwork = false,
  });
  final String message;
  final String? code;
  final int? statusCode;
  final bool isNetwork;

  bool get isTokenRejection =>
      code != null || statusCode == 400 || statusCode == 401;

  @override
  String toString() => message;
}

class OAuthCallbackResult {
  const OAuthCallbackResult({required this.code});
  final String code;
}

String normalizeServerUrl(String input, {String? defaultScheme}) {
  var url = input.trim();
  if (url.isEmpty) return url;
  if (!url.contains('://')) {
    final scheme = defaultScheme ?? (kReleaseMode ? 'https' : 'http');
    url = '$scheme://$url';
  }
  while (url.endsWith('/')) {
    url = url.substring(0, url.length - 1);
  }
  return url;
}

String? validateServerUrl(String input, {bool requireHttps = kReleaseMode}) {
  final normalized = normalizeServerUrl(
    input,
    defaultScheme: requireHttps ? 'https' : null,
  );
  final uri = Uri.tryParse(normalized);
  final scheme = uri?.scheme.toLowerCase();
  if (normalized.isEmpty ||
      uri == null ||
      uri.host.isEmpty ||
      (scheme != 'http' && scheme != 'https')) {
    return 'URL server tidak valid.';
  }
  if (requireHttps && scheme != 'https') {
    return 'URL server wajib menggunakan HTTPS.';
  }
  return null;
}

OAuthCallbackResult parseOAuthCallback(
  Uri uri, {
  required String redirectUri,
  required String expectedState,
}) {
  final redirect = Uri.parse(redirectUri);
  if (uri.scheme != redirect.scheme ||
      uri.host != redirect.host ||
      uri.path != redirect.path) {
    throw const OAuthException('Redirect URI tidak dikenali.');
  }
  final error = uri.queryParameters['error'];
  if (error != null && error.isNotEmpty) {
    throw OAuthException(
      uri.queryParameters['error_description'] ?? 'Login dibatalkan: $error',
      code: error,
    );
  }
  final state = uri.queryParameters['state'];
  if (state == null || state != expectedState) {
    throw const OAuthException('State OAuth tidak valid.');
  }
  final code = uri.queryParameters['code'];
  if (code == null || code.isEmpty) {
    throw const OAuthException('Kode otorisasi tidak ditemukan.');
  }
  return OAuthCallbackResult(code: code);
}

class OAuthService {
  OAuthService({Dio? dio})
    : _dio =
          dio ??
          Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 20),
              receiveTimeout: const Duration(seconds: 25),
              headers: const {'Accept': 'application/json'},
            ),
          );

  final Dio _dio;

  Uri buildAuthorizationUri({
    required String serverUrl,
    required PkcePair pkce,
    String clientId = AppConfig.oauthClientId,
    String redirectUri = AppConfig.oauthRedirectUri,
    List<String> scopes = AppConfig.oauthScopes,
  }) {
    final base = normalizeServerUrl(serverUrl);
    final uri = Uri.parse('$base${AppConfig.oauthAuthorizePath}');
    return uri.replace(
      queryParameters: {
        'client_id': clientId,
        'response_type': 'code',
        'redirect_uri': redirectUri,
        'scope': scopes.join(' '),
        'state': pkce.state,
        'code_challenge': pkce.challenge,
        'code_challenge_method': pkce.method,
      },
    );
  }

  Future<OAuthTokens> exchangeCode({
    required String serverUrl,
    required String code,
    required String codeVerifier,
    String clientId = AppConfig.oauthClientId,
    String redirectUri = AppConfig.oauthRedirectUri,
  }) async {
    return _tokenRequest(serverUrl, {
      'grant_type': 'authorization_code',
      'code': code,
      'redirect_uri': redirectUri,
      'client_id': clientId,
      'code_verifier': codeVerifier,
    });
  }

  Future<OAuthTokens> refresh({
    required String serverUrl,
    required String refreshToken,
    String clientId = AppConfig.oauthClientId,
  }) async {
    return _tokenRequest(serverUrl, {
      'grant_type': 'refresh_token',
      'refresh_token': refreshToken,
      'client_id': clientId,
    });
  }

  Future<void> revoke({
    required String serverUrl,
    required String token,
    String tokenTypeHint = 'access_token',
    String clientId = AppConfig.oauthClientId,
  }) async {
    try {
      await _dio.post(
        '${normalizeServerUrl(serverUrl)}${AppConfig.oauthRevokePath}',
        data: {
          'token': token,
          'token_type_hint': tokenTypeHint,
          'client_id': clientId,
        },
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
    } catch (_) {
      // Revoke bersifat best-effort; token lokal tetap dihapus.
    }
  }

  Future<OAuthTokens> _tokenRequest(
    String serverUrl,
    Map<String, String> form,
  ) async {
    try {
      final response = await _dio.post(
        '${normalizeServerUrl(serverUrl)}${AppConfig.oauthTokenPath}',
        data: form,
        options: Options(contentType: Headers.formUrlEncodedContentType),
      );
      return _parseTokenResponse(response.data);
    } on DioException catch (e) {
      throw _oauthErrorFromDio(e);
    }
  }

  OAuthTokens _parseTokenResponse(dynamic data) {
    if (data is! Map) {
      throw const OAuthException('Respons token dari server tidak valid.');
    }
    final map = Map<String, dynamic>.from(data);
    final error = asString(map['error']);
    if (error != null) {
      throw OAuthException(
        asString(map['error_description']) ?? 'Otorisasi gagal: $error',
        code: error,
      );
    }
    final tokens = OAuthTokens.fromJson(map);
    if (tokens.accessToken.isEmpty) {
      throw const OAuthException(
        'access_token tidak ada dalam respons server.',
      );
    }
    return tokens;
  }

  OAuthException _oauthErrorFromDio(DioException error) {
    final data = error.response?.data;
    Map<String, dynamic>? map;
    if (data is Map) {
      map = Map<String, dynamic>.from(data);
    } else if (data is String && data.trim().startsWith('{')) {
      try {
        final decoded = jsonDecode(data);
        if (decoded is Map) map = Map<String, dynamic>.from(decoded);
      } catch (_) {}
    }
    final status = error.response?.statusCode;
    if (map != null) {
      final code = asString(map['error']);
      final desc = asString(map['error_description']);
      if (code != null || desc != null) {
        return OAuthException(
          desc ?? 'Otorisasi gagal: $code',
          code: code,
          statusCode: status,
        );
      }
      final message = asString(map['message']);
      if (message != null && message.isNotEmpty) {
        return OAuthException(message, statusCode: status);
      }
    }
    final apiError = ApiException.fromDio(error);
    return OAuthException(
      apiError.message,
      statusCode: apiError.statusCode,
      isNetwork: apiError.isNetwork,
    );
  }
}
