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
