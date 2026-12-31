import 'dart:io' show Platform;

import 'package:uuid/uuid.dart';

import '../config/app_config.dart';
import '../storage/session_store.dart';

Future<String> getOrCreateDeviceId(SessionStore store) async {
  final existing = await store.read(AppConfig.keyDeviceId);
  if (existing != null && existing.isNotEmpty) return existing;
  final id = const Uuid().v4();
  await store.write(AppConfig.keyDeviceId, id);
  return id;
}

Future<Map<String, String>> buildSfaClientHeaders(SessionStore store) async => {
  'X-SFA-Device-Id': await getOrCreateDeviceId(store),
  'X-SFA-App-Version': AppConfig.appVersion,
  'X-SFA-Platform': Platform.operatingSystem,
};
