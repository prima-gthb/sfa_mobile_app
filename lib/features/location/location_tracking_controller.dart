import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/config_providers.dart';
import '../../core/geo/location_service.dart';
import '../attendance/attendance_providers.dart';
import '../auth/auth_controller.dart';
import '../sync/sync_controller.dart';
import 'location_repository.dart';

class LocationTrackingState {
  const LocationTrackingState({
    this.active = false,
    this.queuedPoints = 0,
    this.lastPointAt,
    this.error,
  });

  final bool active;
  final int queuedPoints;
  final DateTime? lastPointAt;
  final String? error;

  LocationTrackingState copyWith({
    bool? active,
    int? queuedPoints,
    DateTime? lastPointAt,
    String? error,
    bool clearError = false,
  }) => LocationTrackingState(
    active: active ?? this.active,
    queuedPoints: queuedPoints ?? this.queuedPoints,
    lastPointAt: lastPointAt ?? this.lastPointAt,
    error: clearError ? null : (error ?? this.error),
  );
}

class LocationTrackingController extends Notifier<LocationTrackingState> {
  StreamSubscription<DeviceLocation>? _subscription;
  int _generation = 0;
  String? _deviceId;
  DateTime? _lastSyncAttempt;

  @override
  LocationTrackingState build() {
    ref.onDispose(() {
      _subscription?.cancel();
      _subscription = null;
    });
    return const LocationTrackingState();
  }

  Future<void> start({
    required Duration interval,
    required int distanceFilterMeters,
  }) async {
    if (_subscription != null) return;
    final generation = ++_generation;
    try {
      final deviceId = await ref.read(deviceIdProvider.future);
      if (generation != _generation) return;
      _deviceId = deviceId;
      final stream = ref.read(locationServiceProvider).watchPosition(
        interval: interval,
        distanceFilterMeters: distanceFilterMeters,
      );
      state = const LocationTrackingState(active: true);
      _subscription = stream.listen(
        (point) => _handlePoint(point, generation),
        onError: (Object error) {
          if (generation != _generation) return;
          _subscription?.cancel();
          _subscription = null;
          state = LocationTrackingState(
            active: false,
            error: error is LocationException ? error.message : error.toString(),
          );
        },
        cancelOnError: true,
      );
    } catch (error) {
      if (generation != _generation) return;
      state = LocationTrackingState(
        active: false,
        error: error is LocationException ? error.message : error.toString(),
      );
    }
  }

  void stop() {
    _generation++;
    _subscription?.cancel();
    _subscription = null;
    _deviceId = null;
    state = const LocationTrackingState();
  }

  Future<void> _handlePoint(DeviceLocation point, int generation) async {
    if (generation != _generation) return;
    final config = ref.read(sfaConfigProvider);
    if (point.isMocked && config.mockLocationAction == 'block') {
      state = state.copyWith(error: 'Mock location terdeteksi; titik tidak dicatat.');
      return;
    }
    final deviceId = _deviceId;
    if (deviceId == null) return;
    try {
      await ref.read(locationRepositoryProvider).enqueuePoint(point, deviceId);
      if (generation != _generation) return;
      state = state.copyWith(
        queuedPoints: state.queuedPoints + 1,
        lastPointAt: point.timestamp,
        clearError: true,
      );
      await ref.read(syncControllerProvider.notifier).notifyLocalChange();
      _maybeSync();
    } catch (error) {
      if (generation != _generation) return;
      state = state.copyWith(
        error: error is LocationException ? error.message : error.toString(),
      );
    }
  }

  void _maybeSync() {
    final now = DateTime.now();
    if (_lastSyncAttempt != null &&
        now.difference(_lastSyncAttempt!) < const Duration(seconds: 30)) {
      return;
    }
    _lastSyncAttempt = now;
    unawaited(
      ref.read(syncControllerProvider.notifier).syncNow(pull: false),
    );
  }
}

final locationTrackingControllerProvider =
    NotifierProvider<LocationTrackingController, LocationTrackingState>(
      LocationTrackingController.new,
    );

final shouldTrackLocationProvider = Provider<bool>((ref) {
  final auth = ref.watch(authControllerProvider);
  if (!auth.isLoggedIn) return false;
  final config = ref.watch(sfaConfigProvider);
  if (!config.locationTrackingEnabled) return false;
  final attendance = ref.watch(attendanceStatusProvider).asData?.value;
  if (attendance == null || !attendance.clockedIn) return false;
  if (!config.requireLocationConsent) return true;
  final consent = ref.watch(locationConsentProvider).asData?.value;
  return consent?.given ?? false;
});
