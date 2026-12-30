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

  Future<TodayRoute> todayRoute() async {
    final owner = _owner;
    try {
      final route = await _api.todayRoute();
      if (owner != null) {
        await _db.cacheTodayRoute(route, owner: owner);
      }
      return route;
    } on ApiException {
      if (owner != null) {
        final cached = await _db.getCachedTodayRoute(
          owner: owner,
          date: DateTime.now(),
        );
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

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
        final cached = await _db.getCachedVisits(owner: owner);
        final local = cached
            .where(
              (v) =>
                  v.isLocal &&
                  !visits.any(
                    (s) => s.name == v.name || (v.uuid != null && s.uuid == v.uuid),
                  ),
            )
            .toList();
        return VisitsResult(
          visits: [...local, ...visits],
          syncedAt: DateTime.now(),
        );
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

  Future<Visit> detail(String name) async {
    final owner = _owner;
    try {
      final visit = await _api.visitDetail(name);
      if (owner != null) {
        await _db.cacheVisits([visit], owner: owner);
      }
      return visit;
    } on ApiException {
      if (owner != null) {
        final cached = await _db.getCachedVisit(name, owner: owner);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<Visit> checkin(Map<String, dynamic> payload) async {
    final visit = await _api.checkin(payload);
    await cacheVisit(visit);
    return visit;
  }

  Future<Visit> checkout(Map<String, dynamic> payload) async {
    final visit = await _api.checkout(payload);
    await cacheVisit(visit);
    return visit;
  }

  Future<void> cacheVisit(Visit visit) async {
    final owner = _owner;
    if (owner != null) {
      await _db.cacheVisits([visit], owner: owner);
    }
  }

  Future<void> removeCachedVisit(String name) async {
    final owner = _owner;
    if (owner != null) {
      await _db.removeCachedVisit(name, owner: owner);
    }
  }
}

final visitRepositoryProvider = Provider<VisitRepository>(
  (ref) => VisitRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(currentOwnerProvider),
  ),
);
