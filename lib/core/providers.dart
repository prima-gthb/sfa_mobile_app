import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/auth/auth_controller.dart';
import 'network/api_client.dart';
import 'network/sfa_api.dart';

final apiClientProvider = Provider<ApiClient>((ref) {
  final auth = ref.watch(authControllerProvider);
  return ApiClient(
    serverUrl: auth.serverUrl,
    tokenReader: () async =>
        ref.read(authControllerProvider).tokens?.accessToken,
    tokenRefresher: () => ref.read(authControllerProvider.notifier).refreshTokens(),
    onUnauthorized: () => ref.read(authControllerProvider.notifier).forceLogout(),
  );
});

final sfaApiProvider =
    Provider<SfaApi>((ref) => SfaApi(ref.watch(apiClientProvider)));
