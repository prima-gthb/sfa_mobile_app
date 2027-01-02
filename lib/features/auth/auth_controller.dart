import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/auth/oauth_service.dart';
import '../../core/auth/pkce.dart';
import '../../core/config/app_config.dart';
import '../../core/db/app_database.dart';
import '../../core/device/device_id.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/sfa_config.dart';
import '../../core/models/user_profile.dart';
import '../../core/network/api_client.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/storage/session_store.dart';

enum AuthStatus { bootstrapping, loggedOut, authorizing, loggedIn }

class AuthState {
  const AuthState({
    required this.status,
    required this.serverUrl,
    this.tokens,
    this.profile,
    this.config,
    this.error,
    this.busy = false,
  });

  final AuthStatus status;
  final String serverUrl;
  final OAuthTokens? tokens;
  final UserProfile? profile;
  final SfaConfig? config;
  final String? error;
  final bool busy;

  bool get isLoggedIn => status == AuthStatus.loggedIn && tokens != null;
  bool get isAuthorizing => status == AuthStatus.authorizing;
}

final oauthServiceProvider = Provider<OAuthService>((ref) => OAuthService());

final externalBrowserLauncherProvider =
    Provider<Future<bool> Function(Uri uri)>((ref) {
      return (uri) => launchUrl(uri, mode: LaunchMode.externalApplication);
    });

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

final authApiFactoryProvider = Provider<SfaApi Function(ApiClient)>(
  (ref) => SfaApi.new,
);

const cachedIdentityKey = 'auth_cached_identity_v1';

class AuthController extends Notifier<AuthState> {
  PkcePair? _pendingPkce;
  String? _pendingServerUrl;
  Future<bool>? _refreshInFlight;

  @override
  AuthState build() => AuthState(
    status: AuthStatus.bootstrapping,
    serverUrl: AppConfig.initialServerUrl,
  );

  Future<void> bootstrap() async {
    final store = ref.read(sessionStoreProvider);
    final savedUrl = await store.read(AppConfig.keyServerUrl);
    final rawServerUrl = (savedUrl == null || savedUrl.trim().isEmpty)
        ? AppConfig.initialServerUrl
        : savedUrl;
    final urlError = rawServerUrl.isEmpty
        ? null
        : validateServerUrl(rawServerUrl);
    final serverUrl = urlError == null
        ? normalizeServerUrl(rawServerUrl)
        : AppConfig.initialServerUrl;
    if (urlError != null) {
      await store.delete(AppConfig.keyServerUrl);
      await store.delete(AppConfig.keyAccessToken);
      await store.delete(AppConfig.keyRefreshToken);
      await store.delete(AppConfig.keyExpiresAt);
      state = AuthState(
        status: AuthStatus.loggedOut,
        serverUrl: serverUrl,
        error: urlError,
      );
      return;
    }
    final accessToken = await store.read(AppConfig.keyAccessToken);
    final refreshToken = await store.read(AppConfig.keyRefreshToken);

    if (accessToken == null || accessToken.isEmpty) {
      state = AuthState(status: AuthStatus.loggedOut, serverUrl: serverUrl);
      return;
    }
    final tokens = OAuthTokens(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    state = AuthState(
      status: AuthStatus.bootstrapping,
      serverUrl: serverUrl,
      tokens: tokens,
    );
    try {
      await _loadProfile();
    } catch (e) {
      if (e is ApiException && e.isUnauthorized) {
        bool refreshed = false;
        String? refreshError;
        try {
          refreshed = await refreshTokens();
        } catch (refreshException) {
          refreshError = _errorMessage(refreshException);
        }
        if (refreshed) {
          try {
            await _loadProfile();
            return;
          } catch (retryError) {
            if (retryError is ApiException && retryError.isUnauthorized) {
              await _clearSession(serverUrl: serverUrl);
              state = AuthState(
                status: AuthStatus.loggedOut,
                serverUrl: serverUrl,
                tokens: state.tokens ?? tokens,
                error: _errorMessage(retryError),
              );
              return;
            }
            await _restoreOfflineSession(serverUrl, tokens, retryError);
            return;
          }
        }
        if (refreshError != null) {
          await _restoreOfflineSession(serverUrl, tokens, e);
          return;
        }
        await _clearSession(serverUrl: serverUrl);
        state = AuthState(
          status: AuthStatus.loggedOut,
          serverUrl: serverUrl,
          tokens: tokens,
          error: _errorMessage(e),
        );
        return;
      }
      await _restoreOfflineSession(serverUrl, tokens, e);
    }
  }

  Future<void> _restoreOfflineSession(
    String serverUrl,
    OAuthTokens tokens,
    Object error,
  ) async {
    final cached = await _readCachedIdentity(serverUrl);
    if (cached != null) {
      final owner = OwnerScope(
        server: normalizeServerUrl(serverUrl),
        user: cached.profile.user.trim(),
      );
      if (owner.isValid) {
        await ref.read(appDatabaseProvider).claimLegacyOwner(owner);
      }
      state = AuthState(
        status: AuthStatus.loggedIn,
        serverUrl: state.serverUrl,
        tokens: state.tokens ?? tokens,
        profile: cached.profile,
        config: cached.config,
      );
      return;
    }
    state = AuthState(
      status: AuthStatus.loggedOut,
      serverUrl: state.serverUrl,
      tokens: state.tokens ?? tokens,
      error: _errorMessage(error),
    );
  }

  Future<_CachedIdentity?> _readCachedIdentity(String serverUrl) async {
    final raw = await ref.read(sessionStoreProvider).read(cachedIdentityKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      final data = Map<String, dynamic>.from(decoded);
      final server = (data['server'] ?? '').toString();
      if (server.isEmpty ||
          normalizeServerUrl(server) != normalizeServerUrl(serverUrl)) {
        return null;
      }
      final profileRaw = data['profile'];
      final configRaw = data['config'];
      if (profileRaw is! Map || configRaw is! Map) return null;
      final profile = UserProfile.fromJson(Map<String, dynamic>.from(profileRaw));
      if (profile.user.trim().isEmpty) return null;
      final config = SfaConfig.fromJson(Map<String, dynamic>.from(configRaw));
      return _CachedIdentity(profile: profile, config: config);
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveCachedIdentity({
    required String serverUrl,
    required UserProfile profile,
    required SfaConfig config,
  }) async {
    await ref.read(sessionStoreProvider).write(
      cachedIdentityKey,
      jsonEncode({
        'server': normalizeServerUrl(serverUrl),
        'user': profile.user,
        'profile': profile.toJson(),
        'config': config.toJson(),
      }),
    );
  }

  Future<void> beginLogin(String rawServerUrl) async {
    final urlError = validateServerUrl(rawServerUrl);
    if (urlError != null) {
      state = AuthState(
        status: AuthStatus.loggedOut,
        serverUrl: state.serverUrl,
        error: urlError,
      );
      return;
    }
    final serverUrl = normalizeServerUrl(rawServerUrl);
    state = AuthState(
      status: AuthStatus.loggedOut,
      serverUrl: serverUrl,
      busy: true,
    );
    await ref
        .read(sessionStoreProvider)
        .write(AppConfig.keyServerUrl, serverUrl);

    final pingClient = ApiClient(
      serverUrl: serverUrl,
      tokenReader: () async => null,
    );
    final reachable = await pingClient.ping();
    if (!reachable) {
      state = AuthState(
        status: AuthStatus.loggedOut,
        serverUrl: serverUrl,
        error: 'Server tidak dapat dihubungi. Periksa URL dan jaringan.',
      );
      return;
    }

    final pkce = generatePkce();
    _pendingPkce = pkce;
    _pendingServerUrl = serverUrl;
    final authUri = ref
        .read(oauthServiceProvider)
        .buildAuthorizationUri(serverUrl: serverUrl, pkce: pkce);
    final launched = await ref.read(externalBrowserLauncherProvider)(authUri);
    if (!launched) {
      _pendingPkce = null;
      _pendingServerUrl = null;
      state = AuthState(
        status: AuthStatus.loggedOut,
        serverUrl: serverUrl,
        error: 'Tidak dapat membuka browser untuk login.',
      );
      return;
    }
    state = AuthState(status: AuthStatus.authorizing, serverUrl: serverUrl);
  }

  Future<void> handleRedirect(Uri uri) async {
    final redirect = Uri.parse(AppConfig.oauthRedirectUri);
    if (uri.scheme != redirect.scheme ||
        uri.host != redirect.host ||
        uri.path != redirect.path) {
      return;
    }
    final pending = _pendingPkce;
    final serverUrl = _pendingServerUrl ?? state.serverUrl;
    if (pending == null) {
      state = AuthState(
        status: AuthStatus.loggedOut,
        serverUrl: serverUrl,
        error: 'Sesi login tidak ditemukan. Silakan ulangi login.',
      );
      return;
    }
    try {
      final result = parseOAuthCallback(
        uri,
        redirectUri: AppConfig.oauthRedirectUri,
        expectedState: pending.state,
      );
      state = AuthState(
        status: AuthStatus.authorizing,
        serverUrl: serverUrl,
        busy: true,
      );
      final tokens = await ref
          .read(oauthServiceProvider)
          .exchangeCode(
            serverUrl: serverUrl,
            code: result.code,
            codeVerifier: pending.verifier,
          );
      await _persistTokens(tokens, previousRefresh: null);
      _pendingPkce = null;
      _pendingServerUrl = null;
      state = AuthState(
        status: AuthStatus.authorizing,
        serverUrl: serverUrl,
        tokens: tokens,
      );
      await _loadProfile();
    } catch (e) {
      _pendingPkce = null;
      _pendingServerUrl = null;
      await _clearSession(serverUrl: serverUrl);
      state = AuthState(
        status: AuthStatus.loggedOut,
        serverUrl: serverUrl,
        error: _errorMessage(e),
      );
    }
  }

  Future<bool> refreshTokens() {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;
    final future = _refreshTokensOnce();
    _refreshInFlight = future;
    future.whenComplete(() {
      if (identical(_refreshInFlight, future)) _refreshInFlight = null;
    }).ignore();
    return future;
  }

  Future<bool> _refreshTokensOnce() async {
    final refreshToken =
        state.tokens?.refreshToken ??
        await ref.read(sessionStoreProvider).read(AppConfig.keyRefreshToken);
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final newTokens = await ref
          .read(oauthServiceProvider)
          .refresh(serverUrl: state.serverUrl, refreshToken: refreshToken);
      final merged = OAuthTokens(
        accessToken: newTokens.accessToken,
        refreshToken: newTokens.refreshToken ?? refreshToken,
        expiresIn: newTokens.expiresIn,
        scope: newTokens.scope,
        tokenType: newTokens.tokenType,
      );
      await _persistTokens(merged, previousRefresh: refreshToken);
      state = AuthState(
        status: state.status,
        serverUrl: state.serverUrl,
        tokens: merged,
        profile: state.profile,
        config: state.config,
        error: state.error,
        busy: state.busy,
      );
      return true;
    } on OAuthException catch (e) {
      if (e.isTokenRejection) return false;
      rethrow;
    } on ApiException catch (e) {
      if (e.isUnauthorized) return false;
      rethrow;
    }
  }

  Future<void> reloadProfile() async {
    if (state.tokens == null) return;
    try {
      await _loadProfile();
    } catch (e) {
      state = AuthState(
        status: state.status,
        serverUrl: state.serverUrl,
        tokens: state.tokens,
        profile: state.profile,
        config: state.config,
        error: _errorMessage(e),
      );
    }
  }

  Future<bool> logout() async {
    final owner = _ownerForState();
    final db = ref.read(appDatabaseProvider);
    if (owner != null) {
      final active = await db.activeOutboxCount(owner);
      if (active > 0) return false;
    }
    final token = state.tokens?.accessToken;
    final serverUrl = state.serverUrl;
    if (token != null && token.isNotEmpty) {
      await ref
          .read(oauthServiceProvider)
          .revoke(serverUrl: serverUrl, token: token);
    }
    _pendingPkce = null;
    _pendingServerUrl = null;
    if (owner != null) {
      await db.clearOwnerData(owner);
    }
    await _clearSession(serverUrl: serverUrl);
    state = AuthState(status: AuthStatus.loggedOut, serverUrl: serverUrl);
    return true;
  }

  OwnerScope? _ownerForState() {
    final user = state.profile?.user.trim() ?? '';
    final server = state.serverUrl.trim();
    if (user.isEmpty || server.isEmpty) return null;
    return OwnerScope(server: server, user: user);
  }

  void forceLogout() {
    _pendingPkce = null;
    _pendingServerUrl = null;
    final serverUrl = state.serverUrl;
    state = AuthState(
      status: AuthStatus.loggedOut,
      serverUrl: serverUrl,
      error: 'Sesi berakhir. Silakan login kembali.',
    );
    Future<void>(() async {
      await _clearSession(serverUrl: serverUrl);
    });
  }

  void clearError() {
    if (state.error == null) return;
    state = AuthState(
      status: state.status,
      serverUrl: state.serverUrl,
      tokens: state.tokens,
      profile: state.profile,
      config: state.config,
    );
  }

  ApiClient _clientForSession() => ApiClient(
    serverUrl: state.serverUrl,
    tokenReader: () async => state.tokens?.accessToken,
    tokenRefresher: refreshTokens,
    onUnauthorized: forceLogout,
    headersReader: () async =>
        buildSfaClientHeaders(ref.read(sessionStoreProvider)),
  );

  Future<void> _loadProfile() async {
    final tokens = state.tokens;
    if (tokens == null) {
      throw const OAuthException('Token tidak tersedia.');
    }
    final api = ref.read(authApiFactoryProvider)(_clientForSession());
    final profile = await api.fetchMe();
    final config = await api.fetchConfig();
    final owner = OwnerScope(
      server: state.serverUrl.trim(),
      user: profile.user.trim(),
    );
    if (owner.isValid) {
      await ref.read(appDatabaseProvider).claimLegacyOwner(owner);
    }
    await _saveCachedIdentity(
      serverUrl: state.serverUrl,
      profile: profile,
      config: config,
    );
    state = AuthState(
      status: AuthStatus.loggedIn,
      serverUrl: state.serverUrl,
      tokens: state.tokens ?? tokens,
      profile: profile,
      config: config,
    );
  }

  Future<void> _persistTokens(
    OAuthTokens tokens, {
    required String? previousRefresh,
  }) async {
    final store = ref.read(sessionStoreProvider);
    await store.write(AppConfig.keyAccessToken, tokens.accessToken);
    final refresh = tokens.refreshToken ?? previousRefresh;
    if (refresh != null && refresh.isNotEmpty) {
      await store.write(AppConfig.keyRefreshToken, refresh);
    }
    final expiresAt = tokens.expiresAt(DateTime.now());
    if (expiresAt != null) {
      await store.write(
        AppConfig.keyExpiresAt,
        expiresAt.toUtc().toIso8601String(),
      );
    }
  }

  Future<void> _clearSession({required String serverUrl}) async {
    final store = ref.read(sessionStoreProvider);
    await store.delete(AppConfig.keyAccessToken);
    await store.delete(AppConfig.keyRefreshToken);
    await store.delete(AppConfig.keyExpiresAt);
    await store.delete(cachedIdentityKey);
    await store.write(AppConfig.keyServerUrl, serverUrl);
  }

  String _errorMessage(Object error) {
    if (error is OAuthException) return error.message;
    if (error is ApiException) return error.message;
    return error.toString();
  }
}

class _CachedIdentity {
  const _CachedIdentity({required this.profile, required this.config});
  final UserProfile profile;
  final SfaConfig config;
}
