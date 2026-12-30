import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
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
  VisitRepository(this._api, this._db, this._owner);

  final SfaApi _api;
  final AppDatabase _db;
  final OwnerScope? _owner;

  Future<TodayRoute> todayRoute() async => await _api.todayRoute();

  Future<VisitsResult> listVisits({String? dateFrom, String? dateTo}) async {
    final owner = _owner;
    try {
      final visits = await _api.listVisits(
        dateFrom: dateFrom,
        dateTo: dateTo,
        limit: 50,
      );
      if (owner != null) {
        await _db.cacheVisits(visits, owner: owner);
      }
      return VisitsResult(visits: visits, syncedAt: DateTime.now());
    } on ApiException {
      if (owner != null) {
        final cached = await _db.getCachedVisits(owner: owner);
        if (cached.isNotEmpty) {
          return VisitsResult(
            visits: cached,
            syncedAt: await _db.visitsSyncedAt(owner: owner),
            fromCache: true,
          );
        }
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
    ref.watch(currentOwnerProvider),
  ),
);
