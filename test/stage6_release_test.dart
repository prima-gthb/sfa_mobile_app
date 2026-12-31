import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sfa_mobile/core/config_providers.dart';
import 'package:sfa_mobile/core/models/sfa_config.dart';
import 'package:sfa_mobile/core/models/supervision.dart';
import 'package:sfa_mobile/core/models/user_profile.dart';
import 'package:sfa_mobile/core/theme/app_theme.dart';
import 'package:sfa_mobile/features/supervision/supervision_providers.dart';
import 'package:sfa_mobile/features/supervision/supervision_repository.dart';
import 'package:sfa_mobile/features/supervision/supervision_screen.dart';

class _FakeSupervisionRepository implements SupervisionRepository {
  _FakeSupervisionRepository() {
    final now = DateTime(2026, 1, 1);
    _range = PeriodRange(period: 'today', fromDate: now, toDate: now);
  }

  late final PeriodRange _range;

  @override
  Future<SupervisionSummary> summary({
    String period = 'today',
    String? salesPerson,
  }) async => SupervisionSummary(period: _range);

  @override
  Future<SupervisionTeam> team() async => SupervisionTeam(
    members: [
      TeamMember(
        salesPerson: 'SP-1',
        salesPersonName: 'Sales Satu',
        consentGiven: true,
        lastLocation: LocationPoint(
          name: 'L1',
          recordedAt: DateTime(2026, 1, 1, 8),
          latitude: -5.14,
          longitude: 119.43,
          accuracy: 5,
        ),
      ),
    ],
  );

  @override
  Future<SupervisionCalls> calls({
    String period = 'today',
    String? salesPerson,
  }) async => SupervisionCalls(period: _range);

  @override
  Future<List<SupervisionVisit>> visits({
    String period = 'today',
    String? salesPerson,
    int limit = 200,
  }) async => const [];

  @override
  Future<SupervisionRoutes> routes({
    String period = 'today',
    String? salesPerson,
  }) async => SupervisionRoutes(period: _range);

  @override
  Future<SupervisionAlertResult> alerts({
    String period = 'today',
    String? salesPerson,
  }) async => SupervisionAlertResult(period: _range);

  @override
  Future<SupervisionLocation> location({
    String? date,
    String? salesPerson,
  }) async => SupervisionLocation(
    date: DateTime(2026, 1, 1),
    retentionDays: 30,
    retentionCutoff: DateTime(2025, 12, 2),
  );
}

Future<void> _pumpSupervision(
  WidgetTester tester, {
  required Map<String, dynamic> settings,
}) async {
  await tester.binding.setSurfaceSize(const Size(320, 640));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userProfileProvider.overrideWithValue(
          const UserProfile(
            user: 'manager@example.test',
            fullName: 'Sales Manager',
            roles: ['Sales Manager'],
          ),
        ),
        sfaConfigProvider.overrideWithValue(SfaConfig(settings: settings)),
        supervisionRepositoryProvider.overrideWithValue(
          _FakeSupervisionRepository(),
        ),
      ],
      child: MaterialApp(
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(1.5)),
          child: child!,
        ),
        home: const SupervisionScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  final finder = find.text(label);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Tab Lokasi disembunyikan bila location_tracking_enabled = 0', (
    tester,
  ) async {
    await _pumpSupervision(
      tester,
      settings: const {'location_tracking_enabled': 0},
    );

    expect(find.text('Lokasi'), findsNothing);
    expect(find.text('Peringatan'), findsOneWidget);
    expect(tester.widget<TabBar>(find.byType(TabBar)).tabs, hasLength(4));

    await _tapTab(tester, 'Tim');
    expect(find.textContaining('Lokasi terakhir'), findsNothing);
    expect(find.text('Sales Satu'), findsOneWidget);
  });

  testWidgets('Tab Lokasi tersembunyi secara default bila setting tidak ada', (
    tester,
  ) async {
    await _pumpSupervision(tester, settings: const {});

    expect(find.text('Lokasi'), findsNothing);
    expect(tester.widget<TabBar>(find.byType(TabBar)).tabs, hasLength(4));
  });

  testWidgets('Tab Lokasi tampil bila location_tracking_enabled = 1', (
    tester,
  ) async {
    await _pumpSupervision(
      tester,
      settings: const {'location_tracking_enabled': 1},
    );

    expect(find.text('Lokasi'), findsOneWidget);
    expect(tester.widget<TabBar>(find.byType(TabBar)).tabs, hasLength(5));

    await _tapTab(tester, 'Tim');
    expect(find.textContaining('Lokasi terakhir'), findsOneWidget);

    await _tapTab(tester, 'Lokasi');
    expect(find.textContaining('Masa simpan 30 hari'), findsOneWidget);
  });
}
