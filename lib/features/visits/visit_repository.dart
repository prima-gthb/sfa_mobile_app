import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/models/today_route.dart';
import '../../core/models/visit.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';

class VisitsResult {
  const VisitsResult({
    required this.visits,
    this.syncedAt,
    this.fromCache = false,
  });

  final List<Visit> visits;
  final DateTime? syncedAt;
  final bool fromCache;
}

class VisitRepository {
  VisitRepository(this._api, this._db);

  final SfaApi _api;
  final AppDatabase _db;

  Future<TodayRoute> todayRoute() async => await _api.todayRoute();

  Future<VisitsResult> listVisits({String? dateFrom, String? dateTo}) async {
    try {
      final visits = await _api.listVisits(
        dateFrom: dateFrom,
        dateTo: dateTo,
        limit: 50,
      );
      await _db.cacheVisits(visits);
      return VisitsResult(visits: visits, syncedAt: DateTime.now());
    } on ApiException {
      final cached = await _db.getCachedVisits();
      if (cached.isNotEmpty) {
        return VisitsResult(
          visits: cached,
          syncedAt: await _db.visitsSyncedAt(),
          fromCache: true,
        );
      }
      rethrow;
    }
  }

  Future<Visit> detail(String name) async => await _api.visitDetail(name);

  Future<Visit> checkin(Map<String, dynamic> payload) async =>
      await _api.checkin(payload);

  Future<Visit> checkout(Map<String, dynamic> payload) async =>
      await _api.checkout(payload);
}

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => VisitRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
  ),
);
