import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config/app_config.dart';
import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/models/outlet.dart';
import '../../core/models/outlet_history.dart';
import '../../core/models/submission.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';
import '../sync/sync_repository.dart';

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
  OutletRepository(this._api, this._db, this._owner, [this._sync]);

  final SfaApi _api;
  final AppDatabase _db;
  final OwnerScope? _owner;
  final SyncRepository? _sync;

  static const _requestCacheKey = 'outlet_requests_cache';
  static const _geoTagCacheKey = 'geo_tag_requests_cache';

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

  Future<List<SubmissionItem>> requestList({String? status}) =>
      _listSubmissions(
        key: _requestCacheKey,
        status: status,
        online: () => _api.outletRequestList(status: status),
      );

  Future<List<SubmissionItem>> geoTagList({String? status}) =>
      _listSubmissions(
        key: _geoTagCacheKey,
        status: status,
        online: () => _api.geoTagList(status: status),
      );

  Future<List<SubmissionItem>> _listSubmissions({
    required String key,
    required String? status,
    required Future<List<SubmissionItem>> Function() online,
  }) async {
    final owner = _owner;
    final hasStatus = status != null && status.trim().isNotEmpty;
    try {
      final items = await online();
      if (owner != null && !hasStatus) {
        await _db.setKv(
          key,
          jsonEncode(items.map((e) => e.toJson()).toList()),
          owner: owner,
        );
      }
      return items;
    } on ApiException catch (e) {
      if (!e.isNetwork || owner == null || hasStatus) rethrow;
      final raw = await _db.getKv(key, owner: owner);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is List) {
            return decoded
                .whereType<Map>()
                .map(
                  (e) => SubmissionItem.fromJson(
                    Map<String, dynamic>.from(e),
                  ),
                )
                .toList();
          }
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createRequest(
    Map<String, dynamic> payload, {
    Uint8List? photoBytes,
    String? attachmentName,
  }) => _submitWithPhoto(
    opType: 'outlet_request',
    payload: payload,
    photoBytes: photoBytes,
    attachmentName: attachmentName,
    online: _api.createOutletRequest,
  );

  Future<Map<String, dynamic>> createGeoTag(
    Map<String, dynamic> payload, {
    Uint8List? photoBytes,
    String? attachmentName,
  }) => _submitWithPhoto(
    opType: 'geo_tag',
    payload: payload,
    photoBytes: photoBytes,
    attachmentName: attachmentName,
    online: _api.createGeoTag,
  );

  Future<Map<String, dynamic>> _submitWithPhoto({
    required String opType,
    required Map<String, dynamic> payload,
    required Future<Map<String, dynamic>> Function(Map<String, dynamic>) online,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    final uuid = (payload['uuid'] ?? '').toString();
    if (uuid.isEmpty) {
      throw ArgumentError('uuid wajib diisi untuk operasi $opType.');
    }
    final basePayload = Map<String, dynamic>.from(payload);
    String? photoUrl = basePayload['photo']?.toString();
    if (photoBytes != null && photoBytes.isNotEmpty) {
      try {
        photoUrl = await _api.uploadPrivateFile(
          photoBytes,
          filename: attachmentName ?? '${opType}_$uuid.jpg',
        );
      } on ApiException catch (e) {
        if (!e.isNetwork || _owner == null || _sync == null) rethrow;
        return _queue(
          opType: opType,
          payload: basePayload,
          opUuid: uuid,
          photoBytes: photoBytes,
          attachmentName: attachmentName,
        );
      }
    }
    final sendPayload = photoUrl != null && photoUrl.isNotEmpty
        ? {...basePayload, 'photo': photoUrl}
        : basePayload;
    try {
      return await online(sendPayload);
    } on ApiException catch (e) {
      if (!e.isNetwork || _owner == null || _sync == null) rethrow;
      return _queue(opType: opType, payload: sendPayload, opUuid: uuid);
    }
  }

  Future<Map<String, dynamic>> _queue({
    required String opType,
    required Map<String, dynamic> payload,
    required String opUuid,
    Uint8List? photoBytes,
    String? attachmentName,
  }) async {
    await _sync!.enqueue(
      opType: opType,
      payload: payload,
      opUuid: opUuid,
      photoBytes: photoBytes,
      attachmentName: attachmentName,
    );
    return {
      'queued': true,
      'uuid': opUuid,
      'name': opUuid,
      'status': 'Menunggu sinkron',
    };
  }
}

final outletRepositoryProvider = Provider<OutletRepository>(
  (ref) => OutletRepository(
    ref.watch(sfaApiProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(currentOwnerProvider),
    ref.watch(syncRepositoryProvider),
  ),
);
