import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_controller.dart';
import 'db/owner_scope.dart';
import 'device/device_id.dart';
import 'network/api_client.dart';
import 'network/sfa_api.dart';
import 'storage/session_store.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final auth = ref.watch(authControllerProvider);
  return ApiClient(
    serverUrl: auth.serverUrl,
    tokenReader: () async =>
        ref.read(authControllerProvider).tokens?.accessToken,
    tokenRefresher: () =>
        ref.read(authControllerProvider.notifier).refreshTokens(),
    onUnauthorized: () =>
        ref.read(authControllerProvider.notifier).forceLogout(),
    headersReader: () async =>
        buildSfaClientHeaders(ref.read(sessionStoreProvider)),
  );
});

final sfaApiProvider = Provider<SfaApi>(
  (ref) => SfaApi(ref.watch(apiClientProvider)),
);

/// Pemilik data lokal: server + user yang sedang login.
final currentOwnerProvider = Provider<OwnerScope?>((ref) {
  final auth = ref.watch(authControllerProvider);
  final user = auth.profile?.user.trim() ?? '';
  final server = auth.serverUrl.trim();
  if (!auth.isLoggedIn || user.isEmpty || server.isEmpty) return null;
  return OwnerScope(server: server, user: user);
});
