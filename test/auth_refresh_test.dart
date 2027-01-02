import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/config/app_config.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/storage/session_store.dart';
import 'package:sfa_mobile/features/auth/auth_controller.dart';

import 'support/test_owner.dart';

class _FakeOAuthService extends OAuthService {
  _FakeOAuthService(this.handler);

  Future<OAuthTokens> Function(String serverUrl, String refreshToken) handler;
  int calls = 0;

  @override
  Future<OAuthTokens> refresh({
    required String serverUrl,
    required String refreshToken,
    String clientId = AppConfig.oauthClientId,
  }) {
    calls++;
    return handler(serverUrl, refreshToken);
  }
}

class _LoggedInAuthController extends AuthController {
  @override
  AuthState build() => AuthState(
    status: AuthStatus.loggedIn,
    serverUrl: testOwner.server,
    tokens: const OAuthTokens(
      accessToken: 'old-access',
      refreshToken: 'old-refresh',
    ),
    profile: UserProfile(user: testOwner.user, fullName: 'Sales'),
    config: const SfaConfig(settings: {}),
  );
}

ProviderContainer _container(_FakeOAuthService oauth, MemorySessionStore store) {
  return ProviderContainer(
    overrides: [
      oauthServiceProvider.overrideWithValue(oauth),
      sessionStoreProvider.overrideWithValue(store),
      authControllerProvider.overrideWith(_LoggedInAuthController.new),
    ],
  );
}

void main() {
  test('refresh token paralel memakai satu Future yang sama', () async {
    final completer = Completer<OAuthTokens>();
    final oauth = _FakeOAuthService((_, _) => completer.future);
    final store = MemorySessionStore();
    final container = _container(oauth, store);
    addTearDown(container.dispose);
    final controller = container.read(authControllerProvider.notifier);

    final results = [
      controller.refreshTokens(),
      controller.refreshTokens(),
      controller.refreshTokens(),
    ];
    expect(oauth.calls, 1);
    completer.complete(
      const OAuthTokens(accessToken: 'new-access', refreshToken: 'new-refresh'),
    );
    expect(await Future.wait(results), [true, true, true]);
    expect(oauth.calls, 1);
    expect(controller.state.tokens?.accessToken, 'new-access');
    expect(controller.state.tokens?.refreshToken, 'new-refresh');
    expect(await store.read(AppConfig.keyAccessToken), 'new-access');

    oauth.handler = (_, refreshToken) async {
      expect(refreshToken, 'new-refresh');
      return const OAuthTokens(
        accessToken: 'next-access',
        refreshToken: 'next-refresh',
      );
    };
    expect(await controller.refreshTokens(), isTrue);
    expect(oauth.calls, 2);
    expect(controller.state.tokens?.accessToken, 'next-access');
  });

  test('refresh ditolak server mengembalikan false', () async {
    final oauth = _FakeOAuthService(
      (_, _) async => throw const OAuthException(
        'invalid_grant',
        code: 'invalid_grant',
        statusCode: 400,
      ),
    );
    final store = MemorySessionStore();
    final container = _container(oauth, store);
    addTearDown(container.dispose);
    final controller = container.read(authControllerProvider.notifier);

    expect(await controller.refreshTokens(), isFalse);
    expect(controller.state.isLoggedIn, isTrue);
    expect(controller.state.tokens?.accessToken, 'old-access');
  });

  test('jaringan putus saat refresh tidak menghapus sesi', () async {
    final oauth = _FakeOAuthService(
      (_, _) async => throw const OAuthException(
        'Tidak dapat terhubung ke server.',
        isNetwork: true,
      ),
    );
    final store = MemorySessionStore();
    final container = _container(oauth, store);
    addTearDown(container.dispose);
    final controller = container.read(authControllerProvider.notifier);

    await expectLater(
      controller.refreshTokens(),
      throwsA(isA<OAuthException>()),
    );
    expect(controller.state.isLoggedIn, isTrue);
    expect(controller.state.tokens?.accessToken, 'old-access');
    expect(await store.read(AppConfig.keyAccessToken), isNull);
  });

  test('kegagalan refresh paralel menyelesaikan semua pemanggil', () async {
    final completer = Completer<OAuthTokens>();
    final oauth = _FakeOAuthService((_, _) => completer.future);
    final store = MemorySessionStore();
    final container = _container(oauth, store);
    addTearDown(container.dispose);
    final controller = container.read(authControllerProvider.notifier);

    final first = controller.refreshTokens();
    final second = controller.refreshTokens();
    completer.completeError(
      const OAuthException('invalid_grant', code: 'invalid_grant'),
    );
    expect(await first, isFalse);
    expect(await second, isFalse);
    expect(oauth.calls, 1);
  });
}
