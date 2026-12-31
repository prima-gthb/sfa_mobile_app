import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config_providers.dart';
import 'location_tracking_controller.dart';

class LocationTrackingHost extends ConsumerStatefulWidget {
  const LocationTrackingHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LocationTrackingHost> createState() =>
      _LocationTrackingHostState();
}

class _LocationTrackingHostState extends ConsumerState<LocationTrackingHost> {
  bool _lastShouldTrack = false;

  @override
  Widget build(BuildContext context) {
    final shouldTrack = ref.watch(shouldTrackLocationProvider);
    if (shouldTrack != _lastShouldTrack) {
      _lastShouldTrack = shouldTrack;
      final start = shouldTrack;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final config = ref.read(sfaConfigProvider);
        final controller = ref.read(locationTrackingControllerProvider.notifier);
        if (start) {
          unawaited(
            controller.start(
              interval: Duration(
                seconds: config.locationUpdateIntervalSeconds.clamp(10, 3600),
              ),
              distanceFilterMeters: config.locationDistanceFilterMeters.clamp(
                0,
                5000,
              ),
            ),
          );
        } else {
          controller.stop();
        }
      });
    }
    return widget.child;
  }
}
