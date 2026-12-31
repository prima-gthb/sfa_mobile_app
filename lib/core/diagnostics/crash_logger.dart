import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/sfa_api.dart';

String sanitizeDiagnosticText(Object? value, {int maxLength = 8000}) {
  if (value == null) return '';
  var text = value.toString().replaceAll(RegExp(r'<[^>]*>'), ' ');
  text = text.replaceAllMapped(
    RegExp(r'(bearer\s+)[A-Za-z0-9._~+/=-]+', caseSensitive: false),
    (m) => '${m[1]}[REDACTED]',
  );
  text = text.replaceAllMapped(
    RegExp(
      r'((?:access_token|refresh_token|token|password|passwd|secret|api[_-]?key|authorization)\s*[:=]\s*)([^\s,;]+)',
      caseSensitive: false,
    ),
    (m) => '${m[1]}[REDACTED]',
  );
  text = text.replaceAll(
    RegExp(r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}'),
    '[EMAIL]',
  );
  text = text.replaceAll(RegExp(r'\+?\d[\d\s-]{7,}\d'), '[PHONE]');
  text = text.replaceAll(RegExp(r'\s+'), ' ').trim();
  if (text.length > maxLength) {
    text = '${text.substring(0, maxLength)}…';
  }
  return text;
}

class CrashLogEntry {
  const CrashLogEntry({
    required this.timestamp,
    required this.message,
    this.context,
    this.stack,
  });

  final DateTime timestamp;
  final String message;
  final String? context;
  final String? stack;

  Map<String, dynamic> toJson() => {
    'timestamp': timestamp.toUtc().toIso8601String(),
    'message': message,
    if (context != null) 'context': context,
    if (stack != null) 'stack': stack,
  };

  factory CrashLogEntry.fromJson(Map<String, dynamic> json) => CrashLogEntry(
    timestamp:
        DateTime.tryParse(json['timestamp']?.toString() ?? '') ??
        DateTime.now(),
    message: json['message']?.toString() ?? '',
    context: json['context']?.toString(),
    stack: json['stack']?.toString(),
  );
}

class CrashLogger {
  CrashLogger({this.file, this.maxEntries = 50});

  final File? file;
  final int maxEntries;
  final List<CrashLogEntry> _entries = [];
  Future<void> _writeQueue = Future<void>.value();
  bool _loaded = false;

  Future<void> load() async {
    if (_loaded) return;
    _loaded = true;
    final target = file;
    if (target == null || !await target.exists()) return;
    try {
      final lines = await target.readAsLines();
      for (final line in lines) {
        if (line.trim().isEmpty) continue;
        try {
          final decoded = jsonDecode(line);
          if (decoded is Map) {
            _entries.add(
              CrashLogEntry.fromJson(Map<String, dynamic>.from(decoded)),
            );
          }
        } catch (_) {}
      }
      _trim();
    } catch (_) {}
  }

  List<CrashLogEntry> get entries => List.unmodifiable(_entries);

  void record(Object error, StackTrace? stack, {String? context}) {
    final entry = CrashLogEntry(
      timestamp: DateTime.now(),
      message: sanitizeDiagnosticText(error),
      context: context == null
          ? null
          : sanitizeDiagnosticText(context, maxLength: 1000),
      stack: stack == null ? null : sanitizeDiagnosticText(stack),
    );
    _entries.add(entry);
    _trim();
    _scheduleWrite();
  }

  void _trim() {
    while (_entries.length > maxEntries) {
      _entries.removeAt(0);
    }
  }

  void _scheduleWrite() {
    final target = file;
    if (target == null) return;
    final snapshot = _entries.map((e) => jsonEncode(e.toJson())).join('\n');
    _writeQueue = _writeQueue.then((_) async {
      try {
        await target.parent.create(recursive: true);
        await target.writeAsString(snapshot, flush: true);
      } catch (_) {}
    });
  }

  Future<void> flushWrites() => _writeQueue;

  Future<void> flush(SfaApi api) async {
    await load();
    if (_entries.isEmpty) return;
    final remaining = <CrashLogEntry>[];
    for (final entry in List<CrashLogEntry>.from(_entries)) {
      try {
        await api.logClientError(
          message: entry.message,
          stack: entry.stack,
          context: entry.context,
        );
      } catch (_) {
        remaining.add(entry);
      }
    }
    _entries
      ..clear()
      ..addAll(remaining);
    _scheduleWrite();
    await _writeQueue;
  }
}

final crashLoggerProvider = Provider<CrashLogger>((ref) => CrashLogger());
