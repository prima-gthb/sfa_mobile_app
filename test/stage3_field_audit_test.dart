import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/config/app_config.dart';
import 'package:sfa_mobile/core/config_providers.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/geo/location_guard.dart';
import 'package:sfa_mobile/core/geo/location_service.dart';
import 'package:sfa_mobile/core/media/photo_service.dart';
import 'package:sfa_mobile/core/models/outlet.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/providers.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/outlets/geo_tag_screen.dart';
import 'package:sfa_mobile/features/outlets/noo_request_screen.dart';
import 'package:sfa_mobile/features/outlets/outlet_providers.dart';
import 'package:sfa_mobile/features/outlets/outlet_repository.dart';

import 'support/test_owner.dart';

class _DummyApi extends SfaApi {
  _DummyApi()
    : super(
        ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
      );
}

class _FakeOutletRepository extends OutletRepository {
  _FakeOutletRepository(AppDatabase db) : super(_DummyApi(), db, testOwner);

  Map<String, dynamic>? requestPayload;
  Map<String, dynamic>? geoTagPayload;

  @override
  Future<Map<String, dynamic>> createRequest(
    Map<String, dynamic> payload,
  ) async {
    requestPayload = payload;
    return {'name': 'NOO-TEST-1', ...payload};
  }

  @override
  Future<Map<String, dynamic>> createGeoTag(
    Map<String, dynamic> payload,
  ) async {
    geoTagPayload = payload;
    return {'name': 'GTR-TEST-1', ...payload};
  }
}

class _FakeApiClient extends ApiClient {
  _FakeApiClient()
    : super(serverUrl: 'https://example.test', tokenReader: () async => null);

  @override
  Future<String> uploadFile(
    Uint8List bytes, {
    required String filename,
    bool isPrivate = true,
  }) async => '/private/files/$filename';
}

class _FakePhotoService extends PhotoService {
  @override
  Future<Uint8List?> takePhoto({bool frontCamera = true}) async {
    final image = img.Image(width: 8, height: 8);
    img.fill(image, color: img.ColorRgb8(30, 120, 200));
    return Uint8List.fromList(img.encodeJpg(image));
  }
}

class _FixedLocationService implements LocationService {
  _FixedLocationService({this.accuracy = 5});

  final double accuracy;

  @override
  Future<DeviceLocation> currentPosition() async => DeviceLocation(
    latitude: -5.14,
    longitude: 119.43,
    accuracy: accuracy,
    isMocked: false,
    timestamp: DateTime.utc(2026, 1, 2, 8, 30),
  );

  @override
  Stream<DeviceLocation> watchPosition({
    required Duration interval,
    required int distanceFilterMeters,
  }) => const Stream.empty();
}

Future<void> _pumpAt(
  WidgetTester tester,
  Widget child, {
  required Size size,
  double textScale = 1.0,
  List<Override> overrides = const [],
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: overrides,
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(body: child),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _bringIntoView(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollAndTap(WidgetTester tester, Finder finder) async {
  await _bringIntoView(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _scrollAndTapNoSettle(WidgetTester tester, Finder finder) async {
  await _bringIntoView(tester, finder);
  await tester.tap(finder);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _enterField(
  WidgetTester tester,
  String label,
  String value,
) async {
  final finder = find.widgetWithText(TextFormField, label);
  await _bringIntoView(tester, finder);
  await tester.enterText(finder, value);
  await tester.pump();
}

void main() {
  test('locationRejectionReason menegakkan akurasi minimum dan mock', () {
    const config = SfaConfig(
      settings: {
        'min_gps_accuracy_meters': 20,
        'mock_location_action': 'Block',
      },
    );
    final good = DeviceLocation(
      latitude: -5.14,
      longitude: 119.43,
      accuracy: 8,
      isMocked: false,
      timestamp: DateTime(2026, 1, 1, 8),
    );
    expect(locationRejectionReason(good, config), isNull);

    final poor = DeviceLocation(
      latitude: -5.14,
      longitude: 119.43,
      accuracy: 35,
      isMocked: false,
      timestamp: DateTime(2026, 1, 1, 8),
    );
    expect(
      locationRejectionReason(poor, config, actionLabel: 'Check-in'),
      contains('melebihi batas minimum'),
    );

    final mock = DeviceLocation(
      latitude: -5.14,
      longitude: 119.43,
      accuracy: 5,
      isMocked: true,
      timestamp: DateTime(2026, 1, 1, 8),
    );
    expect(locationRejectionReason(mock, config), contains('Mock location'));
    const warnConfig = SfaConfig(
      settings: {'min_gps_accuracy_meters': 10, 'mock_location_action': 'Warn'},
    );
    expect(locationRejectionReason(mock, warnConfig), isNull);
  });

  test('SfaConfig membaca setting field guard baru', () {
    const config = SfaConfig(
      settings: {
        'outlet_duplicate_radius_meters': 75,
        'outlet_name_similarity_percent': 90,
        'device_time_skew_minutes': 12,
        'late_sync_minutes': 45,
      },
    );
    expect(config.outletDuplicateRadiusMeters, 75);
    expect(config.outletNameSimilarityPercent, 90);
    expect(config.deviceTimeSkewMinutes, 12);
    expect(config.lateSyncMinutes, 45);
  });

  testWidgets(
    'NooRequestScreen mengirim device trace, akurasi, dan foto privat',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final repo = _FakeOutletRepository(db);
      await _pumpAt(
        tester,
        const NooRequestScreen(),
        size: const Size(360, 760),
        overrides: [
          userProfileProvider.overrideWithValue(
            const UserProfile(
              user: 'sales@example.test',
              fullName: 'Sales',
              territories: ['Territory A'],
            ),
          ),
          sfaConfigProvider.overrideWithValue(
            const SfaConfig(
              settings: {
                'require_photo': true,
                'min_gps_accuracy_meters': 20,
                'mock_location_action': 'Block',
              },
            ),
          ),
          locationServiceProvider.overrideWithValue(_FixedLocationService()),
          photoServiceProvider.overrideWithValue(_FakePhotoService()),
          apiClientProvider.overrideWithValue(_FakeApiClient()),
          outletRepositoryProvider.overrideWithValue(repo),
          deviceIdProvider.overrideWith((ref) async => 'device-1'),
        ],
      );

      await _enterField(tester, 'Nama Outlet *', 'Toko Audit');
      await _enterField(tester, 'Alamat *', 'Jl. Audit 1');
      await _scrollAndTap(tester, find.text('Ambil Lokasi'));
      await _scrollAndTap(tester, find.text('Foto *'));
      await _scrollAndTapNoSettle(tester, find.text('Kirim Permintaan'));

      final payload = repo.requestPayload;
      expect(payload, isNotNull);
      expect(payload!['prospect_name'], 'Toko Audit');
      expect(payload['address_line1'], 'Jl. Audit 1');
      expect(payload['territory'], 'Territory A');
      expect(payload['accuracy'], 5);
      expect(payload['device_time'], '2026-01-02T08:30:00.000Z');
      expect(payload['is_mock_location'], 0);
      expect(payload['device_id'], 'device-1');
      expect(payload['app_version'], AppConfig.appVersion);
      expect(payload['photo'], startsWith('/private/files/noo_'));
      expect(find.text('Permintaan Terkirim'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    },
  );

  testWidgets(
    'NooRequestScreen menolak submit tanpa foto di 320 dp',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final repo = _FakeOutletRepository(db);
      await _pumpAt(
        tester,
        const NooRequestScreen(),
        size: const Size(320, 640),
        textScale: 1.5,
        overrides: [
          userProfileProvider.overrideWithValue(
            const UserProfile(
              user: 'sales@example.test',
              fullName: 'Sales',
              territories: ['Territory A'],
            ),
          ),
          sfaConfigProvider.overrideWithValue(
            const SfaConfig(
              settings: {
                'min_gps_accuracy_meters': 20,
                'mock_location_action': 'Block',
              },
            ),
          ),
          locationServiceProvider.overrideWithValue(_FixedLocationService()),
          outletRepositoryProvider.overrideWithValue(repo),
          deviceIdProvider.overrideWith((ref) async => 'device-1'),
        ],
      );

      await _enterField(tester, 'Nama Outlet *', 'Toko Audit');
      await _enterField(tester, 'Alamat *', 'Jl. Audit 1');
      await _scrollAndTap(tester, find.text('Ambil Lokasi'));
      await _scrollAndTap(tester, find.text('Kirim Permintaan'));
      expect(find.text('Foto outlet wajib diambil.'), findsOneWidget);
      expect(repo.requestPayload, isNull);
    },
  );

  testWidgets('GeoTagScreen mengirim device trace dan menolak akurasi buruk', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final repo = _FakeOutletRepository(db);
    const detail = OutletDetail(
      outlet: Outlet(
        name: 'CUST-1',
        customerName: 'Toko Makmur',
        latitude: -5.14,
        longitude: 119.43,
      ),
    );
    await _pumpAt(
      tester,
      const GeoTagScreen(customer: 'CUST-1'),
      size: const Size(360, 760),
      overrides: [
        outletDetailProvider.overrideWith((ref, customer) async => detail),
        sfaConfigProvider.overrideWithValue(
          const SfaConfig(
            settings: {
              'min_gps_accuracy_meters': 20,
              'mock_location_action': 'Block',
            },
          ),
        ),
        locationServiceProvider.overrideWithValue(_FixedLocationService()),
        outletRepositoryProvider.overrideWithValue(repo),
        deviceIdProvider.overrideWith((ref) async => 'device-1'),
      ],
    );
    await _scrollAndTap(tester, find.text('Ambil Lokasi'));
    await _scrollAndTapNoSettle(tester, find.text('Kirim Usulan'));
    final payload = repo.geoTagPayload;
    expect(payload, isNotNull);
    expect(payload!['customer'], 'CUST-1');
    expect(payload['accuracy'], 5);
    expect(payload['device_time'], '2026-01-02T08:30:00.000Z');
    expect(payload['is_mock_location'], 0);
    expect(payload['device_id'], 'device-1');
    expect(payload['app_version'], AppConfig.appVersion);
    expect(find.text('Usulan Geo-tag Terkirim'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await _pumpAt(
      tester,
      const GeoTagScreen(customer: 'CUST-1'),
      size: const Size(320, 640),
      textScale: 1.5,
      overrides: [
        outletDetailProvider.overrideWith((ref, customer) async => detail),
        sfaConfigProvider.overrideWithValue(
          const SfaConfig(
            settings: {
              'min_gps_accuracy_meters': 20,
              'mock_location_action': 'Block',
            },
          ),
        ),
        locationServiceProvider.overrideWithValue(
          _FixedLocationService(accuracy: 50),
        ),
        outletRepositoryProvider.overrideWithValue(repo),
        deviceIdProvider.overrideWith((ref) async => 'device-1'),
      ],
    );
    repo.geoTagPayload = null;
    await _scrollAndTap(tester, find.text('Ambil Lokasi'));
    await _scrollAndTap(tester, find.text('Kirim Usulan'));
    expect(find.textContaining('melebihi batas minimum'), findsOneWidget);
    expect(repo.geoTagPayload, isNull);
  });
}
