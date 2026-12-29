import 'dart:convert';

import 'package:dio/dio.dart';

enum ApiErrorKind {
  network,
  timeout,
  unauthorized,
  forbidden,
  validation,
  notFound,
  server,
  cancelled,
  unknown,
}

class ApiException implements Exception {
  const ApiException({
    required this.message,
    required this.kind,
    this.statusCode,
    this.errorType,
  });

  final String message;
  final ApiErrorKind kind;
  final int? statusCode;
  final String? errorType;

  bool get isUnauthorized => kind == ApiErrorKind.unauthorized;
  bool get isNetwork => kind == ApiErrorKind.network || kind == ApiErrorKind.timeout;

  factory ApiException.fromDio(DioException error) {
    final status = error.response?.statusCode;
    if (error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.receiveTimeout) {
      return const ApiException(
        message: 'Koneksi ke server terlalu lama. Coba lagi.',
        kind: ApiErrorKind.timeout,
      );
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.unknown && error.response == null) {
      return const ApiException(
        message: 'Tidak dapat terhubung ke server. Periksa jaringan dan URL server.',
        kind: ApiErrorKind.network,
      );
    }
    if (error.type == DioExceptionType.cancel) {
      return const ApiException(message: 'Permintaan dibatalkan.', kind: ApiErrorKind.cancelled);
    }
    final parsed = parseFrappeError(error.response?.data);
    final kind = status == null
        ? ApiErrorKind.unknown
        : switch (status) {
            401 => ApiErrorKind.unauthorized,
            403 => ApiErrorKind.forbidden,
            404 => ApiErrorKind.notFound,
            417 || 422 => ApiErrorKind.validation,
            >= 500 => ApiErrorKind.server,
            _ => ApiErrorKind.unknown,
          };
    return ApiException(
      message: parsed.message ?? 'Terjadi kesalahan pada server (${status ?? '-'}).',
      kind: kind,
      statusCode: status,
      errorType: parsed.errorType,
    );
  }

  @override
  String toString() => message;
}

class ParsedFrappeError {
  const ParsedFrappeError({this.message, this.errorType});
  final String? message;
  final String? errorType;
}

ParsedFrappeError parseFrappeError(dynamic data) {
  Map<String, dynamic>? map;
  if (data is Map) {
    map = Map<String, dynamic>.from(data);
  } else if (data is String) {
    try {
      final decoded = jsonDecode(data);
      if (decoded is Map) map = Map<String, dynamic>.from(decoded);
    } catch (_) {
      final text = data.trim();
      if (text.isNotEmpty) return ParsedFrappeError(message: _stripHtml(text));
    }
  }
  if (map == null) return const ParsedFrappeError();

  String? message;
  final serverMessages = map['_server_messages'];
  if (serverMessages is String && serverMessages.isNotEmpty) {
    try {
      final decoded = jsonDecode(serverMessages);
      if (decoded is List && decoded.isNotEmpty) {
        final first = decoded.first;
        if (first is String) {
          try {
            final obj = jsonDecode(first);
            if (obj is Map && obj['message'] != null) {
              message = _stripHtml(obj['message'].toString());
            } else {
              message = _stripHtml(first);
            }
          } catch (_) {
            message = _stripHtml(first);
          }
        }
      }
    } catch (_) {}
  }
  final rawMessage = map['message']?.toString();
  if (message == null && rawMessage != null) message = _stripHtml(rawMessage);
  final rawException = map['exception']?.toString();
  if (message == null && rawException != null) message = _stripHtml(rawException);
  message ??= map['exc_type']?.toString();
  if (message != null && message.contains('\n')) {
    message = message.split('\n').first.trim();
  }
  return ParsedFrappeError(
    message: message?.isEmpty ?? true ? null : message,
    errorType: map['exc_type']?.toString(),
  );
}

String _stripHtml(String input) =>
    input.replaceAll(RegExp(r'<[^>]*>'), '').replaceAll('&amp;', '&').trim();
