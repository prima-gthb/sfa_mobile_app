import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/outlet.dart';
import '../../core/models/outlet_history.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';

class OutletsResult {
  const OutletsResult({
    required this.outlets,
    this.syncedAt,
    this.fromCache = false,
  });

  final List<Outlet> outlets;
  final DateTime? syncedAt;
  final bool fromCache;
}

class OutletRepository {
  OutletRepository(this._api, this._db, this._owner);

  final SfaApi _api;
  final AppDatabase _db;
  final OwnerScope? _owner;

  Future<OutletsResult> getOutlets({String? search}) async {
    final term = search?.trim();
    final owner = _owner;
    try {
      final outlets = await _api.listOutlets(search: term);
      if (term == null || term.isEmpty) {
        if (owner != null) {
          await _db.cacheOutlets(outlets, owner: owner);
        }
        return OutletsResult(outlets: outlets, syncedAt: DateTime.now());
      }
      return OutletsResult(outlets: outlets, syncedAt: DateTime.now());
    } on ApiException {
      if ((term == null || term.isEmpty) && owner != null) {
        final cached = await _db.getCachedOutlets(owner: owner);
        if (cached.isNotEmpty) {
          return OutletsResult(
            outlets: cached,
            syncedAt: await _db.outletsSyncedAt(owner: owner),
            fromCache: true,
          );
        }
      }
      rethrow;
    }
  }

  Future<OutletDetail> getOutletDetail(String customer) async {
    final owner = _owner;
    try {
      final detail = await _api.outletDetail(customer);
      if (owner != null) {
        await _db.cacheOutletDetail(detail, owner: owner);
        if (detail.outlet.name.isNotEmpty) {
          await _db.cacheOutlets([detail.outlet], owner: owner);
        }
      }
      return detail;
    } on ApiException {
      if (owner != null) {
        final cached = await _db.getCachedOutletDetail(customer, owner: owner);
        if (cached != null) return cached;
      }
      rethrow;
    }
  }

  Future<OutletHistory> history(String customer, {int limit = 25}) =>
      _api.outletHistory(customer, limit: limit);

  Future<List<Outlet>> nearby({
    required double latitude,
    required double longitude,
  }) async {
    final outlets = await _api.nearbyOutlets(
      latitude: latitude,
      longitude: longitude,
      radiusKm: AppConfig.defaultNearbyRadiusKm,
      limit: 30,
    );
    final owner = _owner;
    if (owner != null) {
      await _db.cacheOutlets(outlets, owner: owner);
    }
    return outlets;
  }

  Future<Map<String, dynamic>> createRequest(
    Map<String, dynamic> payload,
  ) async => await _api.createOutletRequest(payload);

  Future<Map<String, dynamic>> createGeoTag(
    Map<String, dynamic> payload,
  ) async => await _api.createGeoTag(payload);
}

final outletRepositoryProvider = Provider<OutletRepository>(
  (ref) => OutletRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(currentOwnerProvider),
  ),
);
