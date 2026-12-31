import 'package:flutter/foundation.dart' show defaultTargetPlatform, TargetPlatform;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

class LocationException implements Exception {
  const LocationException(this.message, {this.code = 'location_error'});
  final String message;
  final String code;

  @override
  String toString() => message;
}

class DeviceLocation {
  const DeviceLocation({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
    required this.isMocked,
    required this.timestamp,
    this.gpsStatus = 'On',
  });

  final double latitude;
  final double longitude;
  final double accuracy;
  final bool isMocked;
  final DateTime timestamp;
  final String gpsStatus;

  Map<String, dynamic> toApiPayload() => {
        'latitude': latitude,
        'longitude': longitude,
        'accuracy': accuracy,
        'is_mock_location': isMocked ? 1 : 0,
        'gps_status': gpsStatus,
        'device_time': timestamp.toIso8601String(),
      };
}

abstract class LocationService {
  Future<DeviceLocation> currentPosition();

  /// Stream lokasi untuk pelacakan selama jam kerja.
  /// Implementasi default tidak mengeluarkan titik (mis. pada fake test).
  Stream<DeviceLocation> watchPosition({
    required Duration interval,
    required int distanceFilterMeters,
  }) => const Stream.empty();
}

class GeolocatorLocationService implements LocationService {
  @override
  Future<DeviceLocation> currentPosition() async {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const LocationException(
        'GPS tidak aktif. Aktifkan layanan lokasi perangkat.',
        code: 'gps_off',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Izin lokasi ditolak permanen. Buka pengaturan aplikasi untuk mengaktifkannya.',
        code: 'denied_forever',
      );
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
        'Izin lokasi diperlukan untuk absensi dan kunjungan.',
        code: 'denied',
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 25),
      ),
    );
    return DeviceLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      isMocked: position.isMocked,
      timestamp: position.timestamp,
      gpsStatus: 'On',
    );
  }

  @override
  Stream<DeviceLocation> watchPosition({
    required Duration interval,
    required int distanceFilterMeters,
  }) async* {
    final enabled = await Geolocator.isLocationServiceEnabled();
    if (!enabled) {
      throw const LocationException(
        'GPS tidak aktif. Aktifkan layanan lokasi perangkat.',
        code: 'gps_off',
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.deniedForever) {
      throw const LocationException(
        'Izin lokasi ditolak permanen. Buka pengaturan aplikasi untuk mengaktifkannya.',
        code: 'denied_forever',
      );
    }
    if (permission == LocationPermission.denied) {
      throw const LocationException(
        'Izin lokasi diperlukan untuk pelacakan lokasi.',
        code: 'denied',
      );
    }
    final settings = defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: distanceFilterMeters,
            intervalDuration: interval,
            foregroundNotificationConfig: const ForegroundNotificationConfig(
              notificationTitle: 'SFA Mobile melacak lokasi',
              notificationText:
                  'Lokasi dicatat hanya selama absen masuk sampai absen pulang.',
              notificationChannelName: 'Pelacakan Lokasi SFA',
              setOngoing: true,
              enableWakeLock: true,
            ),
          )
        : LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: distanceFilterMeters,
          );
    yield* Geolocator.getPositionStream(locationSettings: settings).map(
      (position) => DeviceLocation(
        latitude: position.latitude,
        longitude: position.longitude,
        accuracy: position.accuracy,
        isMocked: position.isMocked,
        timestamp: position.timestamp,
        gpsStatus: 'On',
      ),
    );
  }
}

final locationServiceProvider =
    Provider<LocationService>((ref) => GeolocatorLocationService());
