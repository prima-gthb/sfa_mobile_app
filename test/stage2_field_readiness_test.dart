import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite3;
import 'package:sfa_mobile/core/auth/oauth_service.dart';
import 'package:sfa_mobile/core/config_providers.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/db/owner_scope.dart';
import 'package:sfa_mobile/core/device/device_id.dart';
import 'package:sfa_mobile/core/diagnostics/crash_logger.dart';
import 'package:sfa_mobile/core/geo/location_service.dart';
import 'package:sfa_mobile/core/models/attendance.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/api_exception.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/storage/session_store.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/attendance/attendance_providers.dart';
import 'package:sfa_mobile/features/auth/auth_controller.dart';
import 'package:sfa_mobile/features/location/location_consent_card.dart';
import 'package:sfa_mobile/features/location/location_repository.dart';
import 'package:sfa_mobile/features/location/location_tracking_controller.dart';
import 'package:sfa_mobile/features/sync/sync_controller.dart';
import 'package:sfa_mobile/features/sync/sync_repository.dart';

import 'support/test_owner.dart';

class _FakeApi extends SfaApi {
  _FakeApi()
    : super(
        ApiClient(
          serverUrl: 'https://example.test',
          tokenReader: () async => null,
        ),
      );

  bool offline = false;
  Map<String, dynamic> consent = const {'consent_given': 0, 'latest': null};
  final List<Map<String, dynamic>> crashLogs = [];

  @override
  Future<Map<String, dynamic>> consentStatus() async {
    if (offline) {
      throw const ApiException(
        message: 'offline',
        kind: ApiErrorKind.network,
      );
    }
    return consent;
  }

  @override
  Future<Map<String, dynamic>> giveConsent({
    bool consentGiven = true,
    String version = 'v1',
  }) async {
    consent = {
      'consent_given': 1,
      'consent_version': version,
      'consented_at': '2026-01-01T08:00:00.000Z',
    };
    return {
      ...consent,
      'name': 'LC-1',
    };
  }

  @override
  Future<Map<String, dynamic>> logClientError({
    required String message,
    String? stack,
    String? context,
  }) async {
    crashLogs.add({'message': message, 'stack': stack, 'context': context});
    return {'logged': 1};
  }
}

class _FakeLocationRepository extends LocationRepository {
  _FakeLocationRepository(
    _FakeApi api,
    AppDatabase db, {
    required this.consent,
  }) : super(api, SyncRepository(api, db, testOwner), db, testOwner);

  Map<String, dynamic> consent;
  int enqueued = 0;

  @override
  Future<Map<String, dynamic>> consentStatus() async => consent;

  @override
  Future<Map<String, dynamic>> giveConsent({String version = 'v1'}) async {
    consent = {
      'consent_given': 1,
      'consent_version': version,
      'consented_at': '2026-01-01T08:00:00.000Z',
    };
    return consent;
  }

  @override
  Future<void> enqueuePoint(DeviceLocation location, String deviceId) async {
    enqueued++;
    await super.enqueuePoint(location, deviceId);
  }
}

class _FakeLocationService implements LocationService {
  final StreamController<DeviceLocation> controller =
      StreamController<DeviceLocation>.broadcast();

  @override
  Future<DeviceLocation> currentPosition() async => DeviceLocation(
    latitude: -5.14,
    longitude: 119.43,
    accuracy: 8,
    isMocked: false,
    timestamp: DateTime(2026, 1, 1, 8),
  );

  @override
  Stream<DeviceLocation> watchPosition({
    required Duration interval,
    required int distanceFilterMeters,
  }) => controller.stream;
}

class _NoopSyncController extends SyncController {
  @override
  SyncState build() => const SyncState();

  @override
  Future<void> notifyLocalChange() async {}

  @override
  Future<SyncPushReport?> syncNow({bool pull = true}) async => null;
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

class _ResponseAdapter implements HttpClientAdapter {
  _ResponseAdapter(this.capture);

  final void Function(RequestOptions options) capture;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    capture(options);
    return ResponseBody.fromString(
      jsonEncode({'status': 'success', 'data': {}}),
      200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

const _trackingConfig = SfaConfig(
  settings: {
    'location_tracking_enabled': 1,
    'require_location_consent': 1,
    'location_update_interval_seconds': 60,
    'location_distance_filter_meters': 25,
    'mock_location_action': 'Block',
  },
);

void main() {
  test('headers device dan versi aplikasi dikirim di setiap request API', () async {
    final store = MemorySessionStore();
    final captured = <RequestOptions>[];
    final dio = Dio()..httpClientAdapter = _ResponseAdapter(captured.add);
    final client = ApiClient(
      serverUrl: 'https://erp.example.test',
      tokenReader: () async => 'access-token',
      headersReader: () async => buildSfaClientHeaders(store),
      dio: dio,
    );
    await client.getData('auth.me');
    expect(captured, hasLength(1));
    final headers = captured.single.headers;
    final deviceId = await store.read('sfa_device_id');
    expect(deviceId, isNotNull);
    expect(deviceId, isNotEmpty);
    expect(headers['X-SFA-Device-Id'], deviceId);
    expect(headers['X-SFA-App-Version'], '1.0.0');
    expect(headers['Authorization'], 'Bearer access-token');

    await client.getData('auth.me');
    expect(await store.read('sfa_device_id'), deviceId);
    expect(captured.last.headers['X-SFA-Device-Id'], deviceId);
  });

  test('database lama dimigrasikan ke SQLCipher tanpa menghilangkan antrean', () async {
    final dir = await Directory.systemTemp.createTemp('sfa_db_migration_');
    addTearDown(() => dir.delete(recursive: true));
    final dbFile = File('${dir.path}/sfa_mobile.sqlite');
    final legacy = AppDatabase(NativeDatabase(dbFile));
    await legacy.enqueueOutbox(
      owner: testOwner,
      opUuid: 'queue-1',
      opType: 'sales_order',
      payloadJson: '{"uuid":"queue-1","customer":"CUST-1"}',
    );
    await legacy.setKv('legacy_marker', 'keep', owner: testOwner);
    await legacy.close();
    expect(await isPlaintextSqliteFile(dbFile), isTrue);

    final store = MemorySessionStore();
    final migrated = await openAppDatabase(store, directory: dir);
    final entries = await migrated.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(1));
    expect(entries.single.opUuid, 'queue-1');
    expect(entries.single.payloadJson, contains('CUST-1'));
    expect(await migrated.getKv('legacy_marker', owner: testOwner), 'keep');
    await migrated.close();

    final key = await store.read('sfa_db_encryption_key');
    expect(key, isNotNull);
    expect(RegExp(r'^[0-9a-f]{64}$').hasMatch(key!), isTrue);
    expect(await isPlaintextSqliteFile(dbFile), isFalse);

    final raw = sqliteOpenForKeylessRead(dbFile);
    expect(() => raw.select('SELECT count(*) FROM sqlite_master'), throwsA(anything));
    raw.close();

    final reopened = await openAppDatabase(store, directory: dir);
    expect(await reopened.getOutboxEntries(owner: testOwner), hasLength(1));
    await reopened.close();
  });

  test('crash logger menyimpan log tersanitasi dan mengirim lalu menghapus', () async {
    final dir = await Directory.systemTemp.createTemp('sfa_crash_log_');
    addTearDown(() => dir.delete(recursive: true));
    final file = File('${dir.path}/diagnostics.log');
    final logger = CrashLogger(file: file);
    await logger.load();
    logger.record(
      Exception(
        'Bearer supersecret password=hunter2 email user@example.com phone 081234567890',
      ),
      StackTrace.current,
      context: 'token=abc123',
    );
    await logger.flushWrites();
    final rawText = await file.readAsString();
    expect(rawText, isNot(contains('supersecret')));
    expect(rawText, isNot(contains('hunter2')));
    expect(rawText, isNot(contains('user@example.com')));
    expect(rawText, isNot(contains('081234567890')));
    expect(rawText, contains('[REDACTED]'));

    final reloaded = CrashLogger(file: file);
    await reloaded.load();
    expect(reloaded.entries, hasLength(1));
    final api = _FakeApi();
    await reloaded.flush(api);
    expect(api.crashLogs, hasLength(1));
    expect(api.crashLogs.single['message'], contains('[REDACTED]'));
    expect(reloaded.entries, isEmpty);

    final sanitized = sanitizeDiagnosticText(
      'access_token=xyz user@example.com 081234567890',
    );
    expect(sanitized, isNot(contains('xyz')));
    expect(sanitized, contains('[EMAIL]'));
  });

  test('location repository cache consent dan antre titik offline', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi()
      ..consent = const {
        'consent_given': 1,
        'consent_version': 'v1',
        'latest': {'consent_given': 1},
      };
    final sync = SyncRepository(api, db, testOwner);
    final repo = LocationRepository(api, sync, db, testOwner);

    final online = await repo.consentStatus();
    expect(online['consent_given'], 1);
    expect(await db.getKv('location_consent_cache', owner: testOwner), isNotNull);

    api.offline = true;
    final cached = await repo.consentStatus();
    expect(cached['consent_given'], 1);

    await repo.enqueuePoint(
      DeviceLocation(
        latitude: -5.14,
        longitude: 119.43,
        accuracy: 8,
        isMocked: false,
        timestamp: DateTime.utc(2026, 1, 1, 8),
      ),
      'device-1',
    );
    final entries = await db.getOutboxEntries(owner: testOwner);
    expect(entries, hasLength(1));
    expect(entries.single.opType, 'location_point');
    final payload = jsonDecode(entries.single.payloadJson) as Map;
    expect(payload['point_uuid'], entries.single.opUuid);
    expect(payload['device_id'], 'device-1');
    expect(payload['recorded_at'], '2026-01-01T08:00:00.000Z');
  });

  test('pelacakan hanya aktif saat absen masuk dan consent tersedia', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final store = MemorySessionStore();
    final api = _FakeApi();
    final repo = _FakeLocationRepository(
      api,
      db,
      consent: const {
        'consent_given': 1,
        'consent_version': 'v1',
        'latest': {'consent_given': 1},
      },
    );

    Future<bool> compute({required bool clockedIn, required SfaConfig config}) async {
      final container = ProviderContainer(
        overrides: [
          sessionStoreProvider.overrideWithValue(store),
          appDatabaseProvider.overrideWithValue(db),
          sfaConfigProvider.overrideWithValue(config),
          authControllerProvider.overrideWith(
            () => _LoggedInAuthController(testOwner),
          ),
          attendanceStatusProvider.overrideWith(
            (ref) async => AttendanceStatus(clockedIn: clockedIn),
          ),
          locationRepositoryProvider.overrideWithValue(repo),
          deviceIdProvider.overrideWith((ref) async => 'device-1'),
          syncControllerProvider.overrideWith(_NoopSyncController.new),
        ],
      );
      addTearDown(container.dispose);
      await container.read(attendanceStatusProvider.future);
      if (config.requireLocationConsent) {
        await container.read(locationConsentProvider.future);
      }
      return container.read(shouldTrackLocationProvider);
    }

    expect(await compute(clockedIn: true, config: _trackingConfig), isTrue);
    expect(await compute(clockedIn: false, config: _trackingConfig), isFalse);
    expect(
      await compute(
        clockedIn: true,
        config: const SfaConfig(
          settings: {
            'location_tracking_enabled': 0,
            'require_location_consent': 1,
          },
        ),
      ),
      isFalse,
    );
  });

  test('controller tracking mengantre titik dan berhenti saat stop', () async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final store = MemorySessionStore();
    final api = _FakeApi();
    final locationService = _FakeLocationService();
    addTearDown(locationService.controller.close);
    final repo = _FakeLocationRepository(api, db, consent: const {'consent_given': 1});

    final container = ProviderContainer(
      overrides: [
        sessionStoreProvider.overrideWithValue(store),
        appDatabaseProvider.overrideWithValue(db),
        sfaConfigProvider.overrideWithValue(_trackingConfig),
        authControllerProvider.overrideWith(
          () => _LoggedInAuthController(testOwner),
        ),
        locationServiceProvider.overrideWithValue(locationService),
        locationRepositoryProvider.overrideWithValue(repo),
        deviceIdProvider.overrideWith((ref) async => 'dev-track'),
        syncControllerProvider.overrideWith(_NoopSyncController.new),
      ],
    );
    addTearDown(container.dispose);

    final controller = container.read(locationTrackingControllerProvider.notifier);
    await controller.start(
      interval: const Duration(seconds: 60),
      distanceFilterMeters: 25,
    );
    expect(container.read(locationTrackingControllerProvider).active, isTrue);

    locationService.controller.add(
      DeviceLocation(
        latitude: -5.14,
        longitude: 119.43,
        accuracy: 8,
        isMocked: false,
        timestamp: DateTime.utc(2026, 1, 1, 8),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(container.read(locationTrackingControllerProvider).queuedPoints, 1);
    expect(repo.enqueued, 1);
    expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));

    controller.stop();
    expect(container.read(locationTrackingControllerProvider).active, isFalse);
    locationService.controller.add(
      DeviceLocation(
        latitude: -5.15,
        longitude: 119.44,
        accuracy: 8,
        isMocked: false,
        timestamp: DateTime.utc(2026, 1, 1, 8, 1),
      ),
    );
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(repo.enqueued, 1);
    expect(await db.getOutboxEntries(owner: testOwner), hasLength(1));
  });

  testWidgets('kartu consent lokasi 320 dp skala 1.5 dapat memberi persetujuan', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final api = _FakeApi();
    final repo = _FakeLocationRepository(
      api,
      db,
      consent: const {'consent_given': 0},
    );
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionStoreProvider.overrideWithValue(MemorySessionStore()),
          appDatabaseProvider.overrideWithValue(db),
          sfaConfigProvider.overrideWithValue(_trackingConfig),
          authControllerProvider.overrideWith(
            () => _LoggedInAuthController(testOwner),
          ),
          locationRepositoryProvider.overrideWithValue(repo),
          attendanceStatusProvider.overrideWith(
            (ref) async => const AttendanceStatus(clockedIn: false),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.5)),
            child: child!,
          ),
          home: const Scaffold(
            body: SingleChildScrollView(child: LocationConsentCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('giveLocationConsentButton')), findsOneWidget);
    await tester.tap(find.byKey(const Key('giveLocationConsentButton')));
    await tester.pumpAndSettle();
    expect(find.text('Izinkan Pelacakan Lokasi?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmLocationConsentButton')));
    await tester.pumpAndSettle();
    expect(find.textContaining('Persetujuan pelacakan lokasi aktif'), findsOneWidget);
  });
}

sqlite3.Database sqliteOpenForKeylessRead(File file) => sqlite3.sqlite3.open(file.path);
