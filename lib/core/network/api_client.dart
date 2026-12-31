import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../auth/oauth_service.dart';
import '../config/app_config.dart';
import 'api_exception.dart';

typedef TokenReader = Future<String?> Function();
typedef TokenRefresher = Future<bool> Function();

class ApiEnvelope {
  const ApiEnvelope({required this.status, required this.data, this.message});

  final String status;
  final dynamic data;
  final String? message;

  bool get isConflict => status == 'conflict';

  factory ApiEnvelope.fromBody(dynamic body) {
    var payload = body;
    if (payload is Map) {
      final wrapper = Map<String, dynamic>.from(payload);
      final isFrappeWrapper =
          wrapper.containsKey('message') &&
          !wrapper.containsKey('status') &&
          !wrapper.containsKey('data') &&
          (wrapper.length == 1 || !wrapper.containsKey('exc_type'));
      if (isFrappeWrapper) {
        payload = wrapper['message'];
      }
    }
    if (payload is Map) {
      final map = Map<String, dynamic>.from(payload);
      if (map.containsKey('data') &&
          (map.containsKey('status') || map.containsKey('message'))) {
        return ApiEnvelope(
          status: (map['status'] ?? 'success').toString(),
          data: map['data'],
          message: map['message']?.toString(),
        );
      }
      return ApiEnvelope(status: 'success', data: map);
    }
    return ApiEnvelope(status: 'success', data: payload);
  }
}

class ApiClient {
  ApiClient({
    required String serverUrl,
    required this.tokenReader,
    this.tokenRefresher,
    this.onUnauthorized,
    this.headersReader,
    Dio? dio,
  }) : _dio = dio ?? Dio() {
    final normalizedServerUrl = normalizeServerUrl(serverUrl);
    final urlError = validateServerUrl(normalizedServerUrl);
    if (urlError != null) {
      throw ArgumentError(urlError);
    }
    _dio.options = BaseOptions(
      baseUrl: normalizedServerUrl,
      connectTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 40),
      headers: const {'Accept': 'application/json'},
    );
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final extraHeaders = await headersReader?.call();
          if (extraHeaders != null && extraHeaders.isNotEmpty) {
            options.headers.addAll(extraHeaders);
          }
          final token = await tokenReader();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (error, handler) async {
          final request = error.requestOptions;
          final alreadyRetried = request.extra['sfa_retried'] == true;
          if (error.response?.statusCode == 401 &&
              !alreadyRetried &&
              tokenRefresher != null) {
            final refreshed = await tokenRefresher!();
            if (refreshed) {
              try {
                final headers = Map<String, dynamic>.from(request.headers)
                  ..remove('Authorization');
                final response = await _dio.request<dynamic>(
                  request.path,
                  data: request.data,
                  queryParameters: request.queryParameters,
                  options: Options(
                    method: request.method,
                    headers: headers,
                    contentType: request.contentType,
                    responseType: request.responseType,
                    extra: {...request.extra, 'sfa_retried': true},
                  ),
                );
                return handler.resolve(response);
              } catch (_) {
                // lanjut ke handler error di bawah
              }
            }
          }
          if (error.response?.statusCode == 401) {
            onUnauthorized?.call();
          }
          handler.next(error);
        },
      ),
    );
  }

  final TokenReader tokenReader;
  final TokenRefresher? tokenRefresher;
  final void Function()? onUnauthorized;
  final Future<Map<String, String>> Function()? headersReader;
  final Dio _dio;

  Future<bool> ping() async {
    try {
      final response = await _dio.get<dynamic>(
        AppConfig.pingPath,
        options: Options(
          receiveTimeout: const Duration(seconds: 8),
          sendTimeout: const Duration(seconds: 8),
          headers: {'Authorization': null},
        ),
      );
      return response.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<ApiEnvelope> getEnvelope(
    String method, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final response = await _dio.get<dynamic>(
        '${AppConfig.apiPrefix}$method',
        queryParameters: _cleanQuery(query),
      );
      return ApiEnvelope.fromBody(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<ApiEnvelope> postEnvelope(
    String method, {
    Map<String, dynamic>? data,
  }) async {
    try {
      final response = await _dio.post<dynamic>(
        '${AppConfig.apiPrefix}$method',
        data: data ?? const <String, dynamic>{},
      );
      return ApiEnvelope.fromBody(response.data);
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<dynamic> getData(String method, {Map<String, dynamic>? query}) async =>
      (await getEnvelope(method, query: query)).data;

  Future<dynamic> postData(String method, {Map<String, dynamic>? data}) async =>
      (await postEnvelope(method, data: data)).data;

  String get baseUrl => _dio.options.baseUrl;

  Future<List<int>> downloadBytes(String pathOrUrl) async {
    final target = pathOrUrl.startsWith('http')
        ? pathOrUrl
        : '${Uri.parse(_dio.options.baseUrl).origin}$pathOrUrl';
    try {
      final response = await _dio.get<List<int>>(
        target,
        options: Options(responseType: ResponseType.bytes),
      );
      return response.data ?? const [];
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Future<String> uploadFile(
    Uint8List bytes, {
    required String filename,
    bool isPrivate = true,
  }) async {
    try {
      final form = FormData.fromMap({
        'is_private': isPrivate ? 1 : 0,
        'file': MultipartFile.fromBytes(bytes, filename: filename),
      });
      final response = await _dio.post<dynamic>(
        AppConfig.uploadFilePath,
        data: form,
        options: Options(contentType: 'multipart/form-data'),
      );
      final body = response.data;
      if (body is Map) {
        final message = body['message'];
        if (message is Map) {
          final url = message['file_url']?.toString();
          if (url != null && url.isNotEmpty) return url;
        }
        final data = body['data'];
        if (data is Map) {
          final url = data['file_url']?.toString();
          if (url != null && url.isNotEmpty) return url;
        }
      }
      throw const ApiException(
        message: 'Upload berhasil tetapi file_url tidak ditemukan.',
        kind: ApiErrorKind.unknown,
      );
    } on DioException catch (e) {
      throw ApiException.fromDio(e);
    }
  }

  Map<String, dynamic>? _cleanQuery(Map<String, dynamic>? query) {
    if (query == null) return null;
    final cleaned = <String, dynamic>{};
    query.forEach((key, value) {
      if (value != null) cleaned[key] = value;
    });
    return cleaned;
  }
}
