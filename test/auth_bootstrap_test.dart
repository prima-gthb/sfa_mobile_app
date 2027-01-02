import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/config/app_config.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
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

class _FakeAuthApi extends SfaApi {
  _FakeAuthApi()
    : super(
        ApiClient(
          serverUrl: testOwner.server,
          tokenReader: () async => null,
        ),
      );

  Future<UserProfile> Function()? meHandler;
  Future<SfaConfig> Function()? configHandler;
  int meCalls = 0;
  int configCalls = 0;

  @override
  Future<UserProfile> fetchMe() {
    meCalls++;
    return meHandler!();
  }

  @override
  Future<SfaConfig> fetchConfig() {
    configCalls++;
    return configHandler!();
  }
}

class _Harness {
  _Harness({MemorySessionStore? store, AppDatabase? db})
    : store = store ?? MemorySessionStore(),
      db = db ?? AppDatabase.memory();

  final MemorySessionStore store;
  final AppDatabase db;
  final oauth = _FakeOAuthService(
    (_, _) async => throw const OAuthException(
      'invalid_grant',
      code: 'invalid_grant',
      statusCode: 400,
    ),
  );
  final api = _FakeAuthApi();

  bool _closeRegistered = false;

  ProviderContainer create() {
    if (!_closeRegistered) {
      _closeRegistered = true;
      addTearDown(db.close);
    }
    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        appDatabaseProvider.overrideWithValue(db),
        oauthServiceProvider.overrideWithValue(oauth),
        authApiFactoryProvider.overrideWithValue((_) => api),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  Future<void> seedSession() async {
    await store.write(AppConfig.keyServerUrl, testOwner.server);
    await store.write(AppConfig.keyAccessToken, 'access-1');
    await store.write(AppConfig.keyRefreshToken, 'refresh-1');
  }

  void useProfile({String fullName = 'Sales Satu', int radius = 100}) {
    api.meHandler = () async => UserProfile(
      user: testOwner.user,
      fullName: fullName,
      territories: const ['T1'],
      isSfaUser: true,
    );
    api.configHandler = () async => SfaConfig(
      settings: {
        'max_checkin_distance_meters': radius,
        'map_provider': 'OSM',
      },
    );
  }
}

void main() {
  test('bootstrap offline memakai profil dan config tersimpan', () async {
    final harness = _Harness();
    await harness.seedSession();
    harness.useProfile(fullName: 'Sales Tersimpan', radius: 120);
    final first = harness.create().read(authControllerProvider.notifier);
    await first.bootstrap();
    expect(first.state.isLoggedIn, isTrue);
    expect(await harness.store.read(cachedIdentityKey), isNotNull);

    harness.api.meHandler = () async => throw const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    final offline = harness.create().read(authControllerProvider.notifier);
    await offline.bootstrap();

    expect(offline.state.isLoggedIn, isTrue);
    expect(offline.state.profile?.user, testOwner.user);
    expect(offline.state.profile?.fullName, 'Sales Tersimpan');
    expect(offline.state.config?.maxCheckinDistanceMeters, 120);
    expect(await harness.store.read(AppConfig.keyAccessToken), 'access-1');
    expect(await harness.store.read(AppConfig.keyRefreshToken), 'refresh-1');
  });

  test('bootstrap server error tetap memakai data tersimpan', () async {
    final harness = _Harness();
    await harness.seedSession();
    harness.useProfile(fullName: 'Sales Server Error');
    final first = harness.create().read(authControllerProvider.notifier);
    await first.bootstrap();

    harness.api.meHandler = () async => throw const ApiException(
      message: 'Terjadi kesalahan pada server (500).',
      kind: ApiErrorKind.server,
      statusCode: 500,
    );
    final offline = harness.create().read(authControllerProvider.notifier);
    await offline.bootstrap();

    expect(offline.state.isLoggedIn, isTrue);
    expect(offline.state.profile?.fullName, 'Sales Server Error');
    expect(await harness.store.read(AppConfig.keyAccessToken), 'access-1');
  });

  test('cache terikat ke server sehingga server lain tidak memakai cache', () async {
    final harness = _Harness();
    await harness.seedSession();
    harness.useProfile(fullName: 'Sales Server Lama');
    final first = harness.create().read(authControllerProvider.notifier);
    await first.bootstrap();

    await harness.store.write(
      AppConfig.keyServerUrl,
      'https://server-baru.example.test',
    );
    harness.api.meHandler = () async => throw const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    final offline = harness.create().read(authControllerProvider.notifier);
    await offline.bootstrap();

    expect(offline.state.isLoggedIn, isFalse);
    expect(offline.state.profile, isNull);
    expect(await harness.store.read(AppConfig.keyAccessToken), 'access-1');
  });

  test('refresh gagal karena jaringan tidak menghapus sesi', () async {
    final harness = _Harness();
    await harness.seedSession();
    harness.useProfile(fullName: 'Sales Offline');
    final first = harness.create().read(authControllerProvider.notifier);
    await first.bootstrap();

    harness.api.meHandler = () async => throw const ApiException(
      message: 'Token kedaluwarsa.',
      kind: ApiErrorKind.unauthorized,
      statusCode: 401,
    );
    harness.oauth.handler = (_, _) async => throw const OAuthException(
      'Tidak dapat terhubung ke server.',
      isNetwork: true,
    );
    final offline = harness.create().read(authControllerProvider.notifier);
    await offline.bootstrap();

    expect(offline.state.isLoggedIn, isTrue);
    expect(offline.state.profile?.fullName, 'Sales Offline');
    expect(await harness.store.read(AppConfig.keyAccessToken), 'access-1');
  });

  test('server menolak refresh token menghapus sesi dan cache', () async {
    final harness = _Harness();
    await harness.seedSession();
    harness.useProfile(fullName: 'Sales Ditolak');
    final first = harness.create().read(authControllerProvider.notifier);
    await first.bootstrap();

    harness.api.meHandler = () async => throw const ApiException(
      message: 'Token kedaluwarsa.',
      kind: ApiErrorKind.unauthorized,
      statusCode: 401,
    );
    final offline = harness.create().read(authControllerProvider.notifier);
    await offline.bootstrap();

    expect(offline.state.isLoggedIn, isFalse);
    expect(await harness.store.read(AppConfig.keyAccessToken), isNull);
    expect(await harness.store.read(AppConfig.keyRefreshToken), isNull);
    expect(await harness.store.read(cachedIdentityKey), isNull);
  });

  test('reloadProfile menyegarkan profil dan config tersimpan', () async {
    final harness = _Harness();
    await harness.seedSession();
    harness.useProfile(fullName: 'Sales Lama', radius: 100);
    final first = harness.create().read(authControllerProvider.notifier);
    await first.bootstrap();

    harness.api.meHandler = () async => throw const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    final offline = harness.create().read(authControllerProvider.notifier);
    await offline.bootstrap();
    expect(offline.state.profile?.fullName, 'Sales Lama');

    harness.useProfile(fullName: 'Sales Baru', radius: 250);
    await offline.reloadProfile();
    expect(offline.state.isLoggedIn, isTrue);
    expect(offline.state.profile?.fullName, 'Sales Baru');
    expect(offline.state.config?.maxCheckinDistanceMeters, 250);

    harness.api.meHandler = () async => throw const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    final nextOpen = harness.create().read(authControllerProvider.notifier);
    await nextOpen.bootstrap();
    expect(nextOpen.state.profile?.fullName, 'Sales Baru');
    expect(nextOpen.state.config?.maxCheckinDistanceMeters, 250);
  });

  test('reloadProfile gagal jaringan mempertahankan sesi', () async {
    final harness = _Harness();
    await harness.seedSession();
    harness.useProfile(fullName: 'Sales Stabil');
    final first = harness.create().read(authControllerProvider.notifier);
    await first.bootstrap();

    harness.api.meHandler = () async => throw const ApiException(
      message: 'Tidak dapat terhubung ke server.',
      kind: ApiErrorKind.network,
    );
    await first.reloadProfile();

    expect(first.state.isLoggedIn, isTrue);
    expect(first.state.profile?.fullName, 'Sales Stabil');
    expect(await harness.store.read(AppConfig.keyAccessToken), 'access-1');
  });
}
