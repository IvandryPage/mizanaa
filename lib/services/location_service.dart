import 'dart:async';

import 'package:geolocator/geolocator.dart';

class LocationServiceResult {
  final double? latitude;
  final double? longitude;
  final String? error;
  final LocationServiceState state;

  LocationServiceResult({
    this.latitude,
    this.longitude,
    this.error,
    required this.state,
  });
}

enum LocationServiceState {
  success,
  servicesDisabled,
  permissionDenied,
  permissionDeniedForever,
  timeout,
  error,
}

class LocationService {
  LocationService._();
  static final LocationService instance = LocationService._();

  Future<LocationServiceResult> getCurrentLocation({
    Duration timeout = const Duration(seconds: 8),
  }) async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return LocationServiceResult(
        state: LocationServiceState.servicesDisabled,
        error: 'Location services are disabled',
      );
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return LocationServiceResult(
          state: LocationServiceState.permissionDenied,
          error: 'Location permission denied',
        );
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return LocationServiceResult(
        state: LocationServiceState.permissionDeniedForever,
        error: 'Location permission permanently denied',
      );
    }

    try {
      Future<Position> future = Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );
      Position position = await future.timeout(timeout);
      return LocationServiceResult(
        state: LocationServiceState.success,
        latitude: position.latitude,
        longitude: position.longitude,
      );
    } on TimeoutException {
      try {
        Position? last = await Geolocator.getLastKnownPosition();
        if (last != null) {
          return LocationServiceResult(
            state: LocationServiceState.success,
            latitude: last.latitude,
            longitude: last.longitude,
          );
        }
      } catch (_) {}
      return LocationServiceResult(
        state: LocationServiceState.timeout,
        error: 'Location request timed out',
      );
    } catch (e) {
      return LocationServiceResult(
        state: LocationServiceState.error,
        error: e.toString(),
      );
    }
  }

  Future<void> openLocationSettings() async {
    await Geolocator.openLocationSettings();
  }

  Future<void> openAppSettings() async {
    await Geolocator.openAppSettings();
  }
}
