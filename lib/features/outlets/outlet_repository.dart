import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/db/app_database.dart';
import '../../core/models/outlet.dart';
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
  OutletRepository(this._api, this._db);

  final SfaApi _api;
  final AppDatabase _db;

  Future<OutletsResult> getOutlets({String? search}) async {
    final term = search?.trim();
    try {
      final outlets = await _api.listOutlets(search: term);
      if (term == null || term.isEmpty) {
        await _db.cacheOutlets(outlets);
        return OutletsResult(outlets: outlets, syncedAt: DateTime.now());
      }
      return OutletsResult(outlets: outlets, syncedAt: DateTime.now());
    } on ApiException {
      if (term == null || term.isEmpty) {
        final cached = await _db.getCachedOutlets();
        if (cached.isNotEmpty) {
          return OutletsResult(
            outlets: cached,
            syncedAt: await _db.outletsSyncedAt(),
            fromCache: true,
          );
        }
      }
      rethrow;
    }
  }

  Future<OutletDetail> getOutletDetail(String customer) async =>
      await _api.outletDetail(customer);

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
    await _db.cacheOutlets(outlets);
    return outlets;
  }

  Future<Map<String, dynamic>> createRequest(Map<String, dynamic> payload) async =>
      await _api.createOutletRequest(payload);

  Future<Map<String, dynamic>> createGeoTag(Map<String, dynamic> payload) async =>
      await _api.createGeoTag(payload);
}

final outletRepositoryProvider = Provider<OutletRepository>(
  (ref) => OutletRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
  ),
);
