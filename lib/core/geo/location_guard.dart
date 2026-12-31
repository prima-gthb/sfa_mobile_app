import '../models/sfa_config.dart';
import 'location_service.dart';

/// Mengembalikan pesan penolakan bila lokasi tidak memenuhi kebijakan server.
/// Server tetap menjadi penentu akhir; ini hanya umpan balik cepat di perangkat.
String? locationRejectionReason(
  DeviceLocation location,
  SfaConfig config, {
  String actionLabel = 'Aktivitas',
}) {
  if (location.isMocked && config.mockLocationAction == 'block') {
    return 'Mock location terdeteksi. $actionLabel ditolak.';
  }
  final limit = config.minGpsAccuracyMeters;
  if (limit > 0) {
    if (location.accuracy <= 0) {
      return 'Akurasi GPS tidak valid.';
    }
    if (location.accuracy > limit) {
      return 'Akurasi GPS ${location.accuracy.round()} m melebihi batas minimum '
          '${limit.round()} m.';
    }
  }
  return null;
}
