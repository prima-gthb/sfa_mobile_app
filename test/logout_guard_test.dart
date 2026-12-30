import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/storage/session_store.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/auth/auth_controller.dart';
import 'package:sfa_mobile/features/profile/profile_screen.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';

import 'support/test_owner.dart';

class _FakeAuthController extends AuthController {
  int logoutCalls = 0;

  @override
  AuthState build() => AuthState(
    status: AuthStatus.loggedIn,
    serverUrl: testOwner.server,
    tokens: const OAuthTokens(accessToken: 'token'),
    profile: UserProfile(user: testOwner.user, fullName: 'Sales'),
    config: const SfaConfig(settings: {}),
  );

  @override
  Future<bool> logout() async {
    logoutCalls++;
    return true;
  }
}

class _FakeSyncController extends SyncController {
  int syncCalls = 0;

  @override
  SyncState build() => const SyncState();

  @override
  Future<SyncPushReport?> syncNow({bool pull = true}) async {
    syncCalls++;
    return null;
  }
}

Future<void> _pumpProfile(
  WidgetTester tester, {
  required AppDatabase db,
  required _FakeAuthController auth,
  required _FakeSyncController sync,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appDatabaseProvider.overrideWithValue(db),
        sessionStoreProvider.overrideWithValue(MemorySessionStore()),
        authControllerProvider.overrideWith(() => auth),
        syncControllerProvider.overrideWith(() => sync),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        home: const Scaffold(body: ProfileScreen()),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Keluar'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'Logout ditolak bila masih ada antrean dan menawarkan Sinkron sekarang',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      await db.enqueueOutbox(
        owner: testOwner,
        opUuid: 'pending-op',
        opType: 'sales_order',
        payloadJson: '{}',
      );
      final auth = _FakeAuthController();
      final sync = _FakeSyncController();
      await _pumpProfile(tester, db: db, auth: auth, sync: sync);

      await tester.tap(find.text('Keluar'));
      await tester.pumpAndSettle();

      expect(find.text('Masih ada antrean sinkron'), findsOneWidget);
      expect(find.text('Sinkron sekarang'), findsOneWidget);
      expect(auth.logoutCalls, 0);

      await tester.tap(find.text('Sinkron sekarang'));
      await tester.pumpAndSettle();

      expect(sync.syncCalls, 1);
      expect(auth.logoutCalls, 0);
      expect(find.text('Sinkron belum selesai'), findsOneWidget);
    },
  );

  testWidgets('Logout berjalan setelah antrean kosong', (tester) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final auth = _FakeAuthController();
    final sync = _FakeSyncController();
    await _pumpProfile(tester, db: db, auth: auth, sync: sync);

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Keluar dari aplikasi?'), findsOneWidget);

    final confirm = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.text('Keluar'),
    );
    await tester.tap(confirm);
    await tester.pumpAndSettle();

    expect(auth.logoutCalls, 1);
  });
}
