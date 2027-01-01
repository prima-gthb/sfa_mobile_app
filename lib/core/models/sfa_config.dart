import '../utils/json_utils.dart';

class SfaConfig {
  const SfaConfig({required this.settings, this.serverTime});

  final Map<String, dynamic> settings;
  final DateTime? serverTime;

  factory SfaConfig.fromJson(Map<String, dynamic> data) {
    final rawSettings = asMap(data['settings']);
    return SfaConfig(
      settings: rawSettings.isEmpty ? data : rawSettings,
      serverTime: asDateTime(data['server_time']),
    );
  }

  String get mapProvider => (asString(settings['map_provider']) ?? 'OSM').toUpperCase();
  bool get isGoogleMap => mapProvider == 'GOOGLE';
  String? get osmTileUrl => asString(settings['osm_tile_url']);
  String get osmTileAttribution =>
      asString(settings['osm_tile_attribution']) ?? '© OpenStreetMap contributors';
  String? get googleMobileApiKey => asString(settings['google_mobile_api_key']);
  double get maxCheckinDistanceMeters =>
      asDouble(settings['max_checkin_distance_meters']) ?? 100;
  double get minGpsAccuracyMeters =>
      asDouble(settings['min_gps_accuracy_meters']) ?? 30;
  String get mockLocationAction =>
      (asString(settings['mock_location_action']) ?? 'Block').toLowerCase();
  bool get requirePhoto => asBool(settings['require_photo']);
  bool get requireReasonNoOrder => asBool(settings['require_reason_no_order']);
  bool get allowCheckinOutsideRadius =>
      asBool(settings['allow_checkin_outside_radius']);
  double get outletDuplicateRadiusMeters =>
      asDouble(settings['outlet_duplicate_radius_meters']) ?? 50;
  int get outletNameSimilarityPercent =>
      asInt(settings['outlet_name_similarity_percent']) ?? 85;
  int get deviceTimeSkewMinutes =>
      asInt(settings['device_time_skew_minutes']) ?? 10;
  int get lateSyncMinutes => asInt(settings['late_sync_minutes']) ?? 30;
  bool get locationTrackingEnabled => asBool(settings['location_tracking_enabled']);
  int get locationUpdateIntervalSeconds =>
      asInt(settings['location_update_interval_seconds']) ?? 60;
  int get locationDistanceFilterMeters =>
      asInt(settings['location_distance_filter_meters']) ?? 25;
  int get locationBatchSize => asInt(settings['location_batch_size']) ?? 50;
  int get locationRetentionDays => asInt(settings['location_retention_days']) ?? 30;
  bool get requireLocationConsent => asBool(settings['require_location_consent']);
  String get minAppVersion => asString(settings['min_app_version']) ?? '1.1.2';
  String get attendanceRadiusAction =>
      (asString(settings['attendance_radius_action']) ?? 'Block').toLowerCase();
  String? get attendanceDefaultShiftLocation =>
      asString(settings['attendance_default_shift_location']);
  String get creditLimitAction =>
      (asString(settings['credit_limit_action']) ?? 'Warn').toLowerCase();
  int get offlineStockMaxAgeHours =>
      asInt(settings['offline_stock_max_age_hours']) ?? 24;
  bool get stockWarningEnabled => asBool(settings['stock_warning']);
  int get maxSyncRetries => asInt(settings['max_sync_retries']) ?? 5;
  int get syncPageSize => asInt(settings['sync_page_size']) ?? 200;
  List<String> get visitNoOrderReasons {
    final raw = asString(settings['visit_no_order_reasons']);
    if (raw == null) {
      return const [
        'Toko Tutup',
        'Pemilik Tidak Ada',
        'Stok Masih Ada',
        'Tidak Ada Dana',
        'Harga Tidak Cocok',
        'Lainnya',
      ];
    }
    final lines = raw.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return lines.isEmpty
        ? const ['Toko Tutup', 'Pemilik Tidak Ada', 'Lainnya']
        : lines;
  }

  Map<String, dynamic> toJson() => {
        'settings': settings,
        'server_time': serverTime?.toIso8601String(),
      };
}
