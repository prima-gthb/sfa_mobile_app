import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/config_providers.dart';
import 'package:sfa_mobile/core/db/app_database.dart';
import 'package:sfa_mobile/core/geo/location_service.dart';
import 'package:sfa_mobile/core/models/attendance.dart';
import 'package:sfa_mobile/core/models/billing.dart';
import 'package:sfa_mobile/core/models/credit.dart';
import 'package:sfa_mobile/core/models/outlet.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/supervision.dart' hide RouteStop;
import 'package:sfa_mobile/core/models/today_route.dart';
import 'package:sfa_mobile/core/media/photo_service.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/models/visit.dart';
import 'package:sfa_mobile/core/network/api_client.dart';
import 'package:sfa_mobile/core/network/sfa_api.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/core/utils/format.dart';
import 'package:sfa_mobile/core/widgets/common.dart';
import 'package:sfa_mobile/core/widgets/form_controls.dart';
import 'package:sfa_mobile/features/attendance/attendance_providers.dart';
import 'package:sfa_mobile/features/attendance/attendance_widgets.dart';
import 'package:sfa_mobile/features/billing/billing_providers.dart';
import 'package:sfa_mobile/features/billing/billing_screen.dart';
import 'package:sfa_mobile/features/dashboard/dashboard_providers.dart';
import 'package:sfa_mobile/features/dashboard/dashboard_screen.dart';
import 'package:sfa_mobile/features/home/home_shell.dart';
import 'package:sfa_mobile/features/orders/order_create_screen.dart';
import 'package:sfa_mobile/features/orders/order_providers.dart';
import 'package:sfa_mobile/features/outlets/outlet_providers.dart';
import 'package:sfa_mobile/features/outlets/outlet_repository.dart';
import 'package:sfa_mobile/features/outlets/outlets_screen.dart';
import 'package:sfa_mobile/features/visits/checkin_screen.dart';
import 'package:sfa_mobile/features/visits/visit_providers.dart';

import 'support/test_owner.dart';

class _DummyApi extends SfaApi {
  _DummyApi()
    : super(
        ApiClient(serverUrl: testOwner.server, tokenReader: () async => null),
      );
}

class _FakeOutletRepository extends OutletRepository {
  _FakeOutletRepository(this.outlets, AppDatabase db)
    : super(_DummyApi(), db, testOwner);

  final List<Outlet> outlets;

  @override
  Future<OutletsResult> getOutlets({String? search}) async =>
      OutletsResult(outlets: outlets, syncedAt: DateTime.now());

  @override
  Future<List<Outlet>> nearby({
    required double latitude,
    required double longitude,
  }) async => outlets;

  @override
  Future<OutletDetail> getOutletDetail(String customer) async =>
      OutletDetail(outlet: outlets.first);
}

class _DeniedLocationService implements LocationService {
  @override
  Future<DeviceLocation> currentPosition() async {
    throw const LocationException(
      'Izin lokasi diperlukan untuk absensi dan kunjungan.',
      code: 'denied',
    );
  }

  @override
  Stream<DeviceLocation> watchPosition({
    required Duration interval,
    required int distanceFilterMeters,
  }) => const Stream.empty();
}

class _EmptyPhotoService extends PhotoService {
  @override
  Future<Uint8List?> takePhoto({bool frontCamera = true}) async => null;
}

class _FixedLocationService implements LocationService {
  @override
  Future<DeviceLocation> currentPosition() async => DeviceLocation(
    latitude: -5.14,
    longitude: 119.43,
    accuracy: 5,
    isMocked: false,
    timestamp: DateTime(2026, 1, 1, 8),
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

void main() {
  testWidgets('QtyStepper dan RupiahField pada 320 dp skala 1.5', (
    tester,
  ) async {
    final qtyController = TextEditingController(text: '1');
    final amountController = TextEditingController(text: '1.500.000');
    addTearDown(qtyController.dispose);
    addTearDown(amountController.dispose);
    double? qty;
    await _pumpAt(
      tester,
      ListView(
        padding: const EdgeInsets.all(12),
        children: [
          QtyStepper(
            controller: qtyController,
            onChanged: (value) => qty = value,
          ),
          const SizedBox(height: 12),
          RupiahField(controller: amountController, label: 'Jumlah'),
        ],
      ),
      size: const Size(320, 640),
      textScale: 1.5,
    );
    expect(find.text('Qty'), findsOneWidget);
    expect(find.text('Rp '), findsOneWidget);
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pump();
    expect(qtyController.text, '2');
    expect(qty, 2);
    await tester.enterText(find.byType(TextField).last, '12500');
    await tester.pump();
    expect(amountController.text, '12.500');
    expect(parseRupiahInput(amountController.text), 12500);
    expect(parseRupiahInput('1.234.567,50'), 1234567.5);
    expect(parseRupiahInput('12,5'), 12.5);
    expect(parseRupiahInput('Rp 2.500'), 2500);
  });

  testWidgets(
    'MetricGrid 1 kolom di 320 dp skala 1.5 tanpa nominal terpotong',
    (tester) async {
      await _pumpAt(
        tester,
        ListView(
          padding: const EdgeInsets.all(12),
          children: const [
            MetricGrid(
              items: [
                (
                  'Total Piutang',
                  'Rp 1.234.567.890.000',
                  '123 faktur',
                  Icons.account_balance_wallet_outlined,
                  null,
                ),
                (
                  'Jatuh Tempo',
                  'Rp 987.654.321.000',
                  '45 faktur',
                  Icons.warning_amber_rounded,
                  Colors.redAccent,
                ),
              ],
            ),
          ],
        ),
        size: const Size(320, 640),
        textScale: 1.5,
      );
      final cards = tester.widgetList<Card>(find.byType(Card)).toList();
      expect(cards, hasLength(2));
      final first = tester.getTopLeft(find.byType(MetricCard).at(0));
      final second = tester.getTopLeft(find.byType(MetricCard).at(1));
      expect(second.dy, greaterThan(first.dy));
      expect(second.dx, equals(first.dx));
      expect(find.text('Rp 1.234.567.890.000'), findsOneWidget);
    },
  );

  testWidgets('MetricGrid 2 kolom di 412 dp skala 1.0', (tester) async {
    await _pumpAt(
      tester,
      ListView(
        padding: const EdgeInsets.all(12),
        children: const [
          MetricGrid(
            items: [
              ('A', '1', null, null, null),
              ('B', '2', null, null, null),
              ('C', '3', null, null, null),
            ],
          ),
        ],
      ),
      size: const Size(412, 800),
      textScale: 1.0,
    );
    final first = tester.getTopLeft(find.byType(MetricCard).at(0));
    final second = tester.getTopLeft(find.byType(MetricCard).at(1));
    final third = tester.getTopLeft(find.byType(MetricCard).at(2));
    expect(second.dy, equals(first.dy));
    expect(third.dy, greaterThan(first.dy));
  });

  testWidgets(
    'OutletsScreen 320 dp skala 1.5: tab, chip, izin ditolak, tile belum diatur',
    (tester) async {
      final db = AppDatabase.memory();
      addTearDown(db.close);
      final outlets = [
        const Outlet(
          name: 'CUST-1',
          customerName: 'Toko Makmur Sejahtera Abadi',
          territory: 'Sulawesi Selatan',
          city: 'Makassar',
          latitude: -5.14,
          longitude: 119.43,
        ),
        const Outlet(
          name: 'CUST-2',
          customerName: 'Toko Tanpa Koordinat',
          territory: 'Sulawesi Selatan',
        ),
      ];
      final repo = _FakeOutletRepository(outlets, db);
      await _pumpAt(
        tester,
        const OutletsScreen(),
        size: const Size(320, 640),
        textScale: 1.5,
        overrides: [
          outletRepositoryProvider.overrideWithValue(repo),
          locationServiceProvider.overrideWithValue(_DeniedLocationService()),
          sfaConfigProvider.overrideWithValue(
            const SfaConfig(settings: {'map_provider': 'OSM'}),
          ),
        ],
      );
      expect(find.text('2 outlet'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Terdekat'), findsOneWidget);
      expect(find.text('Daftar'), findsOneWidget);
      expect(find.text('Peta'), findsOneWidget);
      expect(find.text('Toko Makmur Sejahtera Abadi'), findsOneWidget);

      await tester.tap(find.byKey(const Key('outletNearbyChip')));
      await tester.pumpAndSettle();
      expect(find.text('Izin lokasi ditolak'), findsOneWidget);

      await tester.tap(find.byKey(const Key('outletNearbyChip')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Peta'));
      await tester.pumpAndSettle();
      expect(find.textContaining('URL tile OSM belum diatur'), findsOneWidget);
    },
  );

  testWidgets('Tombol Outlet Baru tidak menumpuk tombol Lokasi saya di peta', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    const outlets = [
      Outlet(
        name: 'CUST-1',
        customerName: 'Toko Makmur Sejahtera Abadi',
        territory: 'Sulawesi Selatan',
        latitude: -5.14,
        longitude: 119.43,
      ),
    ];
    await _pumpAt(
      tester,
      Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () {},
          icon: const Icon(Icons.add_business_outlined),
          label: const Text('Outlet Baru'),
        ),
        body: const OutletsScreen(),
      ),
      size: const Size(320, 640),
      textScale: 1.0,
      overrides: [
        outletRepositoryProvider.overrideWithValue(
          _FakeOutletRepository(outlets, db),
        ),
        locationServiceProvider.overrideWithValue(_DeniedLocationService()),
        sfaConfigProvider.overrideWithValue(
          const SfaConfig(settings: {'map_provider': 'OSM'}),
        ),
      ],
    );
    await tester.tap(find.text('Peta'));
    await tester.pumpAndSettle();
    final fabRect = tester.getRect(find.byType(FloatingActionButton));
    final locateRect = tester.getRect(
      find.byKey(const Key('outletMyLocationButton')),
    );
    expect(
      fabRect.overlaps(locateRect),
      isFalse,
      reason: 'FAB Outlet Baru menumpuk tombol Lokasi saya di peta',
    );
  });

  testWidgets('HomeTab 320 dp skala 1.5 memakai grid 2 kolom tanpa overflow', (
    tester,
  ) async {
    await _pumpAt(
      tester,
      const HomeTab(),
      size: const Size(320, 640),
      textScale: 1.5,
      overrides: [
        userProfileProvider.overrideWithValue(
          const UserProfile(
            user: 'sales@example.test',
            fullName: 'Sales Manager',
            roles: ['Sales User', 'Sales Manager', 'Canvasser', 'Stock User'],
            salesPerson: 'SP-1',
          ),
        ),
        attendanceStatusProvider.overrideWith(
          (ref) async => const AttendanceStatus(clockedIn: false),
        ),
        todayRouteProvider.overrideWith(
          (ref) async => TodayRoute(fetchedAt: DateTime(2026, 1, 1)),
        ),
        sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
      ],
    );
    await tester.scrollUntilVisible(
      find.text('Menu'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('Outlet Baru'), findsOneWidget);
    expect(find.text('Cek Stok'), findsOneWidget);
    expect(find.text('Order'), findsNothing);
    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
  });

  testWidgets('HomeTab rute hari ini 320 dp skala 1.5 tanpa overflow', (
    tester,
  ) async {
    final visit = Visit(
      name: 'SV-1',
      customer: 'CUST-1',
      customerName: 'Toko Makmur Sejahtera Abadi',
      status: 'Checked In',
      geoStatus: 'Within Radius',
      checkinTime: DateTime(2027, 1, 2, 8),
    );
    await _pumpAt(
      tester,
      const HomeTab(),
      size: const Size(320, 800),
      textScale: 1.5,
      overrides: [
        userProfileProvider.overrideWithValue(
          const UserProfile(
            user: 'sales@example.test',
            fullName: 'Sales Lapangan',
            roles: ['Sales User', 'Sales Manager', 'Canvasser', 'Stock User'],
            salesPerson: 'SP-1',
          ),
        ),
        attendanceStatusProvider.overrideWith(
          (ref) async => const AttendanceStatus(clockedIn: true),
        ),
        todayRouteProvider.overrideWith(
          (ref) async => TodayRoute(
            fetchedAt: DateTime(2027, 1, 2),
            routePlan: const RoutePlanHeader(name: 'RP-0001', weekOfMonth: 1),
            stops: [
              RouteStop(
                name: 'STOP-1',
                customer: 'CUST-1',
                customerName: 'Toko Makmur Sejahtera Abadi',
                sequence: 1,
                distanceFromPrevKm: 12.5,
                visit: visit,
              ),
              const RouteStop(
                name: 'STOP-2',
                customer: 'CUST-2',
                customerName: 'Toko Kedua Yang Namanya Cukup Panjang',
                sequence: 2,
              ),
            ],
          ),
        ),
        activeVisitProvider.overrideWith((ref) async => visit),
        sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
      ],
    );
    await tester.scrollUntilVisible(
      find.text('RP-0001 • Minggu 1'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('RP-0001 • Minggu 1'), findsOneWidget);
    expect(find.text('2 stop'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Lanjutkan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lanjutkan'), findsOneWidget);
    expect(find.text('Check-in'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AttendanceActionPanel 320 dp skala 1.5 menolak tanpa selfie', (
    tester,
  ) async {
    await _pumpAt(
      tester,
      const AttendanceActionPanel(),
      size: const Size(320, 640),
      textScale: 1.5,
      overrides: [
        attendanceStatusProvider.overrideWith(
          (ref) async => const AttendanceStatus(clockedIn: false),
        ),
        locationServiceProvider.overrideWithValue(_FixedLocationService()),
        photoServiceProvider.overrideWithValue(_EmptyPhotoService()),
        sfaConfigProvider.overrideWithValue(
          const SfaConfig(settings: {'mock_location_action': 'Block'}),
        ),
        userProfileProvider.overrideWithValue(
          const UserProfile(
            user: 'sales@example.test',
            fullName: 'Sales',
            roles: ['Sales User'],
            salesPerson: 'SP-1',
          ),
        ),
      ],
    );
    expect(
      find.text('Selfie dengan watermark wajib diambil saat absen.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Absen Masuk'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Selfie absensi wajib diambil.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('OrderCreateScreen 320 dp skala 1.5: bar bawah dan estimasi', (
    tester,
  ) async {
    await _pumpAt(
      tester,
      const OrderCreateScreen(customer: 'CUST-1', customerName: 'Toko Makmur'),
      size: const Size(320, 640),
      textScale: 1.5,
      overrides: [
        creditStatusProvider.overrideWith(
          (ref, customer) async => const CreditStatus(customer: 'CUST-1'),
        ),
        sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
      ],
    );
    expect(find.text('0 item'), findsOneWidget);
    expect(find.textContaining('DPP (estimasi)'), findsOneWidget);
    expect(find.text('PPN: dihitung server'), findsOneWidget);
    expect(find.text('Estimasi Total'), findsOneWidget);
    expect(find.byKey(const Key('saveOrderDraftButton')), findsOneWidget);
  });

  testWidgets('OutletsScreen lebar 840 dp: daftar kiri dan peta kanan', (
    tester,
  ) async {
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final outlets = [
      const Outlet(
        name: 'CUST-1',
        customerName: 'Toko Makmur Sejahtera Abadi',
        territory: 'Sulawesi Selatan',
        city: 'Makassar',
        latitude: -5.14,
        longitude: 119.43,
      ),
    ];
    await _pumpAt(
      tester,
      const OutletsScreen(),
      size: const Size(840, 600),
      overrides: [
        outletRepositoryProvider.overrideWithValue(
          _FakeOutletRepository(outlets, db),
        ),
        locationServiceProvider.overrideWithValue(_DeniedLocationService()),
        sfaConfigProvider.overrideWithValue(
          const SfaConfig(settings: {'map_provider': 'OSM'}),
        ),
      ],
    );
    expect(find.text('1 outlet'), findsOneWidget);
    expect(find.text('Toko Makmur Sejahtera Abadi'), findsOneWidget);
    expect(find.textContaining('URL tile OSM belum diatur'), findsOneWidget);
    expect(find.text('Peta'), findsNothing);
  });

  testWidgets('HomeTab lebar 840 dp memakai grid 4 kolom', (tester) async {
    await _pumpAt(
      tester,
      const HomeTab(),
      size: const Size(840, 600),
      overrides: [
        userProfileProvider.overrideWithValue(
          const UserProfile(
            user: 'sales@example.test',
            fullName: 'Sales Manager',
            roles: ['Sales User', 'Sales Manager', 'Canvasser', 'Stock User'],
            salesPerson: 'SP-1',
          ),
        ),
        attendanceStatusProvider.overrideWith(
          (ref) async => const AttendanceStatus(clockedIn: false),
        ),
        todayRouteProvider.overrideWith(
          (ref) async => TodayRoute(fetchedAt: DateTime(2026, 1, 1)),
        ),
        sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
      ],
    );
    await tester.scrollUntilVisible(
      find.text('Menu'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 4);
  });

  testWidgets(
    'BillingScreen 320 dp skala 1.5: kartu metrik 1 kolom dan kartu faktur',
    (tester) async {
      final invoice = OutstandingInvoice(
        name: 'INV-1',
        customer: 'CUST-1',
        customerName: 'Toko Sangat Panjang Sekali Namanya',
        outstandingAmount: 9876543,
        currency: 'IDR',
        dueDate: DateTime(2026, 1, 1),
        status: 'Unpaid',
        isOverdue: true,
        daysOverdue: 5,
      );
      await _pumpAt(
        tester,
        const BillingScreen(),
        size: const Size(320, 800),
        textScale: 1.5,
        overrides: [
          billingOutstandingProvider.overrideWith(
            (ref, onlyOverdue) async => BillingOutstandingResult(
              invoices: [invoice],
              summary: const BillingSummary(
                count: 1,
                totalOutstanding: 10000000,
                overdueCount: 1,
                overdueOutstanding: 10000000,
              ),
            ),
          ),
          paymentDraftsProvider.overrideWith(
            (ref, status) async => const <PaymentEntryDraft>[],
          ),
        ],
      );
      // Pastikan kartu angka tersusun 1 kolom.
      final cards = find.byType(MetricCard);
      expect(cards, findsNWidgets(2));
      final firstCard = tester.getTopLeft(cards.at(0));
      final secondCard = tester.getTopLeft(cards.at(1));
      expect(secondCard.dy, greaterThan(firstCard.dy));
      expect(secondCard.dx, equals(firstCard.dx));

      await tester.scrollUntilVisible(
        find.text('Toko Sangat Panjang Sekali Namanya'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      final nameFinder = find.text('Toko Sangat Panjang Sekali Namanya');
      final amountFinder = find.text(formatMoney(9876543, currency: 'IDR'));
      final statusFinder = find.text('Jatuh tempo');
      expect(
        find.descendant(of: find.byType(Card), matching: find.byType(ListTile)),
        findsNothing,
      );
      expect(
        tester.getTopLeft(amountFinder).dy,
        greaterThan(tester.getBottomLeft(nameFinder).dy),
      );
      expect(
        tester.getTopLeft(statusFinder).dy,
        greaterThan(tester.getBottomLeft(nameFinder).dy),
      );
    },
  );

  testWidgets(
    'DashboardScreen 320 dp skala 1.5: kartu angka 1 kolom tanpa overflow',
    (tester) async {
      await _pumpAt(
        tester,
        const DashboardScreen(),
        size: const Size(320, 800),
        textScale: 1.5,
        overrides: [
          userProfileProvider.overrideWithValue(
            const UserProfile(user: 'sales@example.test', fullName: 'Sales'),
          ),
          dashboardProvider.overrideWith(
            (ref, period) async => DashboardData(
              period: const PeriodRange(
                period: 'day',
                fromDate: null,
                toDate: null,
              ),
              totals: const SummaryTotals(
                targetAmount: 123456789000,
                actualAmount: 98765432100,
                outstandingAmount: 5000000,
                targetCalls: 10,
                totalCalls: 5,
                effectiveCalls: 4,
                additionalCalls: 1,
                completedVisits: 3,
                achievementPct: 80,
                strikeRate: 50,
              ),
            ),
          ),
        ],
      );
      final cards = find.byType(MetricCard);
      expect(cards, findsNWidgets(3));
      final first = tester.getTopLeft(cards.at(0));
      final second = tester.getTopLeft(cards.at(1));
      expect(second.dy, greaterThan(first.dy));
      expect(second.dx, equals(first.dx));
    },
  );

  testWidgets(
    'DashboardScreen ringkasan 320 dp skala 1.5: kartu capaian, tren, kunjungan, order tanpa overflow',
    (tester) async {
      final requested = <String>[];
      await _pumpAt(
        tester,
        const DashboardScreen(),
        size: const Size(320, 800),
        textScale: 1.5,
        overrides: [
          userProfileProvider.overrideWithValue(
            const UserProfile(
              user: 'sales@example.test',
              fullName: 'Sales Lapangan',
              salesPerson: 'SP-1',
              company: 'PT Contoh',
            ),
          ),
          dashboardProvider.overrideWith((ref, period) async {
            requested.add(period);
            return DashboardData(
              period: PeriodRange(
                period: period,
                fromDate: DateTime(2027, 1, 1),
                toDate: DateTime(2027, 1, 31),
              ),
              summary: const SalesSummaryRow(
                salesPerson: 'SP-1',
                salesPersonName: 'Sales Lapangan',
                targetAmount: 100000000,
                actualAmount: 87500000,
                salesInvoiceAmount: 65000000,
                orderUnbilledAmount: 12500000,
                achievementPct: 87.5,
                outstandingAmount: 45000000,
                targetCalls: 20,
                totalCalls: 12,
                additionalCalls: 2,
                effectiveCalls: 9,
                strikeRate: 75,
                completedVisits: 8,
                clockedIn: true,
                lastCheckin: null,
                lastSync: SyncSummary(
                  name: 'SYNC-1',
                  status: 'Success',
                  finishedAt: null,
                  totalRecords: 14,
                ),
              ),
              trend: [
                DashboardTrendPoint(
                  date: DateTime(2027, 1, 1),
                  amount: 45000000,
                ),
                DashboardTrendPoint(
                  date: DateTime(2027, 1, 2),
                  amount: 42500000,
                ),
              ],
              recentVisits: [
                SupervisionVisit(
                  name: 'SV-1',
                  customer: 'CUST-1',
                  customerName: 'Toko Makmur Sejahtera Abadi',
                  status: 'Completed',
                  checkinTime: DateTime(2027, 1, 2, 8, 30),
                  geoStatus: 'Valid',
                  hasOrder: true,
                  durationMinutes: 35,
                ),
              ],
              recentOrders: [
                RecentOrder(
                  name: 'SAL-ORD-2027-0001',
                  customer: 'CUST-1',
                  customerName: 'Toko Makmur Sejahtera Abadi',
                  status: 'Paid',
                  transactionDate: DateTime(2027, 1, 2),
                  grandTotal: 12500000,
                  currency: 'IDR',
                ),
              ],
            );
          }),
        ],
      );

      expect(requested, ['today']);
      expect(find.byKey(const Key('dashboardAchievementCard')), findsOneWidget);
      expect(find.byType(MetricCard), findsNWidgets(4));
      expect(find.text('Capaian Omset'), findsOneWidget);
      expect(find.text('Toko Makmur Sejahtera Abadi'), findsNWidgets(2));

      await tester.scrollUntilVisible(
        find.byKey(const Key('dashboardTrendCard')),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('dashboardTrendCard')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Order Terbaru'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Order Terbaru'), findsOneWidget);

      await tester.ensureVisible(find.text('Bulan Ini'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bulan Ini'));
      await tester.pumpAndSettle();
      expect(requested, ['today', 'month']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'DashboardScreen tanpa data menampilkan empty state pada 320 dp skala 1.5',
    (tester) async {
      await _pumpAt(
        tester,
        const DashboardScreen(),
        size: const Size(320, 800),
        textScale: 1.5,
        overrides: [
          userProfileProvider.overrideWithValue(
            const UserProfile(user: 'sales@example.test', fullName: 'Sales'),
          ),
          dashboardProvider.overrideWith(
            (ref, period) async => DashboardData(
              period: PeriodRange(period: period, fromDate: null, toDate: null),
            ),
          ),
        ],
      );
      expect(find.text('Belum ada data dashboard'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Audit ukuran 320/360/412/840 dp dan landscape tanpa overflow', (
    tester,
  ) async {
    final sizes = <(Size, double)>[
      (const Size(320, 640), 1.0),
      (const Size(320, 640), 1.5),
      (const Size(360, 640), 1.0),
      (const Size(360, 640), 1.5),
      (const Size(412, 915), 1.0),
      (const Size(412, 915), 1.5),
      (const Size(840, 600), 1.0),
      (const Size(840, 600), 1.5),
      (const Size(640, 360), 1.0),
      (const Size(640, 360), 1.5),
    ];
    final db = AppDatabase.memory();
    addTearDown(db.close);
    final outlets = [
      const Outlet(
        name: 'CUST-1',
        customerName: 'Toko Makmur Sejahtera Abadi',
        territory: 'Sulawesi Selatan',
        city: 'Makassar',
        latitude: -5.14,
        longitude: 119.43,
      ),
    ];
    for (final entry in sizes) {
      final size = entry.$1;
      final scale = entry.$2;
      await _pumpAt(
        tester,
        const OutletsScreen(),
        size: size,
        textScale: scale,
        overrides: [
          outletRepositoryProvider.overrideWithValue(
            _FakeOutletRepository(outlets, db),
          ),
          locationServiceProvider.overrideWithValue(_DeniedLocationService()),
          sfaConfigProvider.overrideWithValue(
            const SfaConfig(settings: {'map_provider': 'OSM'}),
          ),
        ],
      );
      expect(find.text('1 outlet'), findsOneWidget);
      await _pumpAt(
        tester,
        const HomeTab(),
        size: size,
        textScale: scale,
        overrides: [
          userProfileProvider.overrideWithValue(
            const UserProfile(
              user: 'sales@example.test',
              fullName: 'Sales Manager',
              roles: ['Sales User', 'Sales Manager', 'Canvasser', 'Stock User'],
              salesPerson: 'SP-1',
            ),
          ),
          attendanceStatusProvider.overrideWith(
            (ref) async => const AttendanceStatus(clockedIn: false),
          ),
          todayRouteProvider.overrideWith(
            (ref) async => TodayRoute(fetchedAt: DateTime(2026, 1, 1)),
          ),
          sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
        ],
      );
      expect(find.text('Halo, Sales Manager'), findsOneWidget);
      await _pumpAt(
        tester,
        const OrderCreateScreen(
          customer: 'CUST-1',
          customerName: 'Toko Makmur',
        ),
        size: size,
        textScale: scale,
        overrides: [
          creditStatusProvider.overrideWith(
            (ref, customer) async => const CreditStatus(customer: 'CUST-1'),
          ),
          sfaConfigProvider.overrideWithValue(const SfaConfig(settings: {})),
        ],
      );
      expect(find.byKey(const Key('saveOrderDraftButton')), findsOneWidget);
    }
  });

  testWidgets(
    'CheckinScreen bertahap 1) Lokasi 2) Selfie 3) Check-in pada 320 dp',
    (tester) async {
      await _pumpAt(
        tester,
        const CheckinScreen(customer: 'CUST-1'),
        size: const Size(320, 640),
        textScale: 1.5,
        overrides: [
          outletDetailProvider.overrideWith(
            (ref, customer) async => const OutletDetail(
              outlet: Outlet(name: 'CUST-1', customerName: 'Toko Makmur'),
            ),
          ),
          locationServiceProvider.overrideWithValue(_FixedLocationService()),
          sfaConfigProvider.overrideWithValue(
            const SfaConfig(settings: {'require_photo': false}),
          ),
        ],
      );
      expect(find.text('Langkah 1 dari 3 • Lokasi'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('checkinNextToSelfieButton')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('checkinNextToSelfieButton')));
      await tester.pumpAndSettle();
      expect(find.text('Langkah 2 dari 3 • Selfie'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('checkinNextToSubmitButton')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('checkinNextToSubmitButton')));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, 600));
      await tester.pumpAndSettle();
      expect(find.text('Langkah 3 dari 3 • Check-in'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('checkinSubmitButton')),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('checkinSubmitButton')), findsOneWidget);
    },
  );
}
