import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_controller.dart';
import 'device/device_id.dart';
import 'models/sfa_config.dart';
import 'models/user_profile.dart';
import 'storage/session_store.dart';

final sfaConfigProvider = Provider<SfaConfig>((ref) {
  final config = ref.watch(authControllerProvider).config;
  return config ?? const SfaConfig(settings: {});
});

final userProfileProvider = Provider<UserProfile?>(
  (ref) => ref.watch(authControllerProvider).profile,
);

final deviceIdProvider = FutureProvider<String>(
  (ref) async => getOrCreateDeviceId(ref.watch(sessionStoreProvider)),
);
