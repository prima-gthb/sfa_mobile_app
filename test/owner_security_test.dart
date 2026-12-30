import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/db/owner_scope.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/sync.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/storage/session_store.dart';
import 'package:sfa_mobile/features/auth/auth_controller.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';

import 'support/test_owner.dart';

class _FakeSyncApi extends SfaApi {
  _FakeSyncApi()
    : super(
        ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
      );

  List<Map<String, dynamic>>? lastPushOperations;

  @override
  Future<SyncPushResult> syncPush(
    List<Map<String, dynamic>> operations, {
    String? syncUuid,
  }) async {
    lastPushOperations = operations;
    return SyncPushResult(
      total: operations.length,
      success: operations.length,
      results: [
        for (final op in operations)
          SyncOperationResult(
            opUuid: op['op_uuid'] as String,
            type: op['type'] as String,
            status: 'success',
          ),
      ],
    );
  }

  @override
  Future<Map<String, dynamic>> syncLog(Map<String, dynamic> payload) async => {
    'status': 'success',
    'data': {},
  };
}

class _NoopOAuthService extends OAuthService {
  @override
  Future<void> revoke({
    required String serverUrl,
    required String token,
    String tokenTypeHint = 'access_token',
    String clientId = 'sfa-mobile',
  }) async {}
}

class _LoggedInAuthController extends AuthController {
  _LoggedInAuthController(this.owner);
  final OwnerScope owner;

  @override
  AuthState build() => AuthState(
    status: AuthStatus.loggedIn,
    serverUrl: owner.server,
    tokens: const OAuthTokens(accessToken: 'token'),
    profile: UserProfile(user: owner.user, fullName: 'Sales'),
    config: const SfaConfig(settings: {}),
  );
}

const _otherOwner = OwnerScope(
  server: 'https://other.test',
  user: 'other@example.test',
);

void main() {
  test(
    'pushOutbox hanya mengirim antrean pemilik aktif dengan metadata',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final api = _FakeSyncApi();

      await db.enqueueOutbox(
        owner: testOwner,
        opUuid: 'owner-a-op',
        opType: 'sales_order',
        payloadJson: '{"uuid":"owner-a-op"}',
      );
      await db.enqueueOutbox(
        owner: _otherOwner,
        opUuid: 'owner-b-op',
        opType: 'sales_order',
        payloadJson: '{"uuid":"owner-b-op"}',
      );

      final repo = SyncRepository(api, db, testOwner);
      final report = await repo.pushOutbox();

      expect(report.entriesProcessed, 1);
      expect(api.lastPushOperations, hasLength(1));
      final sent = api.lastPushOperations!.single;
      expect(sent['op_uuid'], 'owner-a-op');
      expect(sent['owner_user'], testOwner.user);
      expect(sent['owner_server'], testOwner.server);

      final own = await db.getOutboxEntries(owner: testOwner);
      expect(own.single.status, 'synced');
      final other = await db.getOutboxEntries(owner: _otherOwner);
      expect(other.single.status, 'pending');
    },
  );

  test(
    'clearOwnerData hanya menghapus data pemilik dan activeOutboxCount',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      await db.enqueueOutbox(
        owner: testOwner,
        opUuid: 'a-active',
        opType: 'sales_order',
        payloadJson: '{}',
      );
      await db.enqueueOutbox(
        owner: testOwner,
        opUuid: 'a-synced',
        opType: 'sales_order',
        payloadJson: '{}',
      );
      await db.updateOutboxEntry(
        'a-synced',
        owner: testOwner,
        status: const Value('synced'),
      );
      await db.enqueueOutbox(
        owner: _otherOwner,
        opUuid: 'b-active',
        opType: 'sales_order',
        payloadJson: '{}',
      );
      await db.setKv('sync_last_pull_at', 'x', owner: testOwner);
      await db.setKv('sync_last_pull_at', 'y', owner: _otherOwner);

      expect(await db.activeOutboxCount(testOwner), 1);

      await db.clearOwnerData(testOwner);

      expect(await db.getOutboxEntries(owner: testOwner), isEmpty);
      expect(await db.getKv('sync_last_pull_at', owner: testOwner), isNull);
      expect(await db.getOutboxEntries(owner: _otherOwner), hasLength(1));
      expect(await db.getKv('sync_last_pull_at', owner: _otherOwner), 'y');
    },
  );

  test(
    'logout ditolak saat antrean aktif dan membersihkan cache saat kosong',
    () async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final store = MemorySessionStore();
      await store.write('x', 'y');
      await db.enqueueOutbox(
        owner: testOwner,
        opUuid: 'pending-op',
        opType: 'sales_order',
        payloadJson: '{}',
      );
      await db.setKv('sync_masters_at', 'now', owner: testOwner);

      final container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          sessionStoreProvider.overrideWithValue(store),
          oauthServiceProvider.overrideWithValue(_NoopOAuthService()),
          authControllerProvider.overrideWith(
            () => _LoggedInAuthController(testOwner),
          ),
        ],
      );
      addTearDown(container.dispose);

      final controller = container.read(authControllerProvider.notifier);
      expect(await controller.logout(), isFalse);
      expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));
      expect(await db.getKv('sync_masters_at', owner: testOwner), 'now');

      await db.updateOutboxEntry(
        'pending-op',
        owner: testOwner,
        status: const Value('synced'),
      );
      expect(await controller.logout(), isTrue);
      expect(await db.getOutboxEntries(owner: testOwner), isEmpty);
      expect(await db.getKv('sync_masters_at', owner: testOwner), isNull);
      expect(
        container.read(authControllerProvider).status,
        AuthStatus.loggedOut,
      );
    },
  );
}
