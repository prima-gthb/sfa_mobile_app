import 'package:material_ui/material_ui.dart';
import 'package:flutter_map/flutter_map.dart' as fm;
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;
import 'package:latlong2/latlong.dart';

import '../models/outlet.dart';
import '../models/sfa_config.dart';

class MapViewData {
  const MapViewData({
    required this.outlets,
    this.userLatitude,
    this.userLongitude,
    this.centerLatitude,
    this.centerLongitude,
  });

  final List<Outlet> outlets;
  final double? userLatitude;
  final double? userLongitude;
  final double? centerLatitude;
  final double? centerLongitude;

  LatLng? get center {
    if (centerLatitude != null && centerLongitude != null) {
      return LatLng(centerLatitude!, centerLongitude!);
    }
    if (userLatitude != null && userLongitude != null) {
      return LatLng(userLatitude!, userLongitude!);
    }
    final withCoords = outlets.where((o) => o.hasCoordinates).toList();
    if (withCoords.isNotEmpty) {
      return LatLng(withCoords.first.latitude!, withCoords.first.longitude!);
    }
    return null;
  }
}

abstract class MapService {
  String get providerId;

  Widget build(
    BuildContext context,
    MapViewData data, {
    void Function(Outlet outlet)? onOutletTap,
  });
}

class _MapUnavailable extends StatelessWidget {
  const _MapUnavailable({required this.message, this.attribution});
  final String message;
  final String? attribution;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.map_outlined, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (attribution != null) ...[
              const SizedBox(height: 8),
              Text(attribution!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

class OsmMapService implements MapService {
  OsmMapService(this.config);

  final SfaConfig config;

  @override
  String get providerId => 'OSM';

  @override
  Widget build(
    BuildContext context,
    MapViewData data, {
    void Function(Outlet outlet)? onOutletTap,
  }) {
    final tileUrl = config.osmTileUrl;
    if (tileUrl == null || tileUrl.isEmpty) {
      return _MapUnavailable(
        message: 'URL tile OSM belum diatur di server (SFA Settings → osm_tile_url). '
            'Gunakan daftar outlet untuk sementara.',
        attribution: config.osmTileAttribution,
      );
    }
    final withCoords = data.outlets.where((o) => o.hasCoordinates).toList();
    final center = data.center ?? const LatLng(-2.5, 118.0);
    return Stack(
      children: [
        fm.FlutterMap(
          options: fm.MapOptions(
            initialCenter: center,
            initialZoom: 12,
            minZoom: 3,
            maxZoom: 19,
          ),
          children: [
            fm.TileLayer(
              urlTemplate: tileUrl,
              userAgentPackageName: 'id.sfa.sfa_mobile',
            ),
            fm.MarkerLayer(
              markers: [
                if (data.userLatitude != null && data.userLongitude != null)
                  fm.Marker(
                    point: LatLng(data.userLatitude!, data.userLongitude!),
                    width: 36,
                    height: 36,
                    child: const Icon(Icons.my_location, color: Colors.blue, size: 28),
                  ),
                for (final outlet in withCoords)
                  fm.Marker(
                    point: LatLng(outlet.latitude!, outlet.longitude!),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: onOutletTap == null ? null : () => onOutletTap(outlet),
                      child: const Icon(Icons.location_on, color: Colors.red, size: 34),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            color: Colors.black54,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(
              config.osmTileAttribution,
              style: const TextStyle(color: Colors.white, fontSize: 10),
            ),
          ),
        ),
      ],
    );
  }
}

class GoogleMapService implements MapService {
  GoogleMapService(this.config);

  final SfaConfig config;

  @override
  String get providerId => 'Google';

  @override
  Widget build(
    BuildContext context,
    MapViewData data, {
    void Function(Outlet outlet)? onOutletTap,
  }) {
    if ((config.googleMobileApiKey ?? '').isEmpty) {
      return const _MapUnavailable(
        message: 'Google Maps mobile API key belum diatur di server.',
        attribution: 'Google Maps',
      );
    }
    final withCoords = data.outlets.where((o) => o.hasCoordinates).toList();
    final center = data.center == null
        ? const gm.LatLng(-2.5, 118.0)
        : gm.LatLng(data.center!.latitude, data.center!.longitude);
    final markers = <gm.Marker>{
      for (final outlet in withCoords)
        gm.Marker(
          markerId: gm.MarkerId(outlet.name),
          position: gm.LatLng(outlet.latitude!, outlet.longitude!),
          onTap: onOutletTap == null ? null : () => onOutletTap(outlet),
        ),
    };
    return Stack(
      children: [
        gm.GoogleMap(
          initialCameraPosition: gm.CameraPosition(target: center, zoom: 12),
          markers: markers,
          myLocationEnabled:
              data.userLatitude != null && data.userLongitude != null,
        ),
        const Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: ColoredBox(
            color: Colors.black54,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(
                'Google Maps',
                style: TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

MapService mapServiceFor(SfaConfig config) =>
    config.isGoogleMap ? GoogleMapService(config) : OsmMapService(config);

/// Kontrak pluggable untuk tahap berikutnya (geocoding & optimasi rute).
abstract class Geocoder {
  String get providerId;
  Future<String?> reverseGeocode(double latitude, double longitude);
}

abstract class MapRouter {
  String get providerId;
  Future<List<LatLng>> optimizeRoute(LatLng origin, List<LatLng> stops);
}
