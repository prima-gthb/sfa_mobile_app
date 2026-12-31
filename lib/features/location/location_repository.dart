import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/config_providers.dart';
import '../../core/db/app_database.dart';
import '../../core/db/owner_scope.dart';
import '../../core/geo/location_service.dart';
import '../../core/models/sfa_config.dart';
import '../../core/network/api_exception.dart';
import '../../core/network/sfa_api.dart';
import '../../core/providers.dart';
import '../../core/utils/json_utils.dart';
import '../sync/sync_repository.dart';

const _consentCacheKey = 'location_consent_cache';

class LocationConsentState {
  const LocationConsentState({
    required this.given,
    required this.required,
    this.version,
    this.consentedAt,
  });

  final bool given;
  final bool required;
  final String? version;
  final DateTime? consentedAt;
}

class LocationRepository {
  LocationRepository(this._api, this._sync, this._db, this._owner);

  final SfaApi _api;
  final SyncRepository _sync;
  final AppDatabase _db;
  final OwnerScope? _owner;

  Future<Map<String, dynamic>> consentStatus() async {
    final owner = _owner;
    try {
      final data = await _api.consentStatus();
      if (owner != null) {
        await _db.setKv(_consentCacheKey, jsonEncode(data), owner: owner);
      }
      return data;
    } on ApiException catch (e) {
      if (!e.isNetwork || owner == null) rethrow;
      final raw = await _db.getKv(_consentCacheKey, owner: owner);
      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map) return Map<String, dynamic>.from(decoded);
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> giveConsent({String version = 'v1'}) async {
    final data = await _api.giveConsent(consentGiven: true, version: version);
    final owner = _owner;
    if (owner != null) {
      final cached = {
        'consent_given': data['consent_given'] ?? 1,
        'consent_version': data['consent_version'] ?? version,
        'consented_at': data['consented_at'],
        'latest': {
          'consent_given': data['consent_given'] ?? 1,
          'consent_version': data['consent_version'] ?? version,
          'consented_at': data['consented_at'],
        },
      };
      await _db.setKv(_consentCacheKey, jsonEncode(cached), owner: owner);
    }
    return data;
  }

  Future<void> enqueuePoint(DeviceLocation location, String deviceId) async {
    final pointUuid = const Uuid().v4();
    final payload = <String, dynamic>{
      'point_uuid': pointUuid,
      'recorded_at': location.timestamp.toUtc().toIso8601String(),
      'latitude': location.latitude,
      'longitude': location.longitude,
      'accuracy': location.accuracy,
      'is_mock_location': location.isMocked ? 1 : 0,
      'gps_status': location.gpsStatus,
      'device_id': deviceId,
    };
    await _sync.enqueue(
      opType: 'location_point',
      payload: payload,
      opUuid: pointUuid,
    );
  }
}

final locationRepositoryProvider = Provider<LocationRepository>((ref) {
  return LocationRepository(
    ref.watch(sfaApiProvider),
    ref.watch(syncRepositoryProvider),
    ref.watch(appDatabaseProvider),
    ref.watch(currentOwnerProvider),
  );
});

class LocationConsentController extends AsyncNotifier<LocationConsentState> {
  @override
  Future<LocationConsentState> build() async {
    final config = ref.watch(sfaConfigProvider);
    final owner = ref.watch(currentOwnerProvider);
    if (owner == null) {
      return LocationConsentState(
        given: false,
        required: config.requireLocationConsent,
      );
    }
    final data = await ref.watch(locationRepositoryProvider).consentStatus();
    return _stateFromApi(data, config);
  }

  Future<void> giveConsent({String version = 'v1'}) async {
    final config = ref.read(sfaConfigProvider);
    state = await AsyncValue.guard(() async {
      final data = await ref
          .read(locationRepositoryProvider)
          .giveConsent(version: version);
      return _stateFromApi({
        ...data,
        'consent_given': data['consent_given'] ?? 1,
        'consent_version': data['consent_version'] ?? version,
      }, config, fallbackGiven: true);
    });
  }

  LocationConsentState _stateFromApi(
    Map<String, dynamic> data,
    SfaConfig config, {
    bool fallbackGiven = false,
  }) {
    final latest = asMap(data['latest']);
    final given =
        asBool(data['consent_given']) ||
        asBool(latest['consent_given']) ||
        fallbackGiven;
    return LocationConsentState(
      given: given,
      required: config.requireLocationConsent,
      version: asString(data['consent_version'] ?? latest['consent_version']),
      consentedAt: asDateTime(
        data['consented_at'] ?? latest['consented_at'],
      ),
    );
  }
}

final locationConsentProvider =
    AsyncNotifierProvider<LocationConsentController, LocationConsentState>(
      LocationConsentController.new,
    );
