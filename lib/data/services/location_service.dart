import 'dart:async';
import 'package:geolocator/geolocator.dart';
import '../../core/config/app_config.dart';

/// GPS and spatial abstraction for BreakdownMap.
///
/// Wraps Geolocator for position/velocity streams and provides
/// H3-compatible cell computation for WebSocket subscriptions.
class LocationService {
  // ── Permissions ─────────────────────────────

  /// Check and request location permissions.
  /// Returns true if permissions are granted.
  Future<bool> ensurePermissions() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      return false;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      return false;
    }

    return true;
  }

  // ── Position ────────────────────────────────

  /// Get the current position (one-shot).
  Future<Position> getCurrentPosition() async {
    return await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 0,
      ),
    );
  }

  /// Continuous position stream for navigation mode.
  ///
  /// Emits a new position every time the device moves [distanceFilter] meters.
  Stream<Position> getPositionStream({int distanceFilter = 10}) {
    return Geolocator.getPositionStream(
      locationSettings: LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: distanceFilter,
      ),
    );
  }

  // ── Velocity ────────────────────────────────

  /// Current speed in km/h from the latest GPS reading.
  ///
  /// Returns 0.0 if speed is not available.
  double speedKmh(Position position) {
    // Geolocator provides speed in m/s
    final speedMs = position.speed;
    if (speedMs < 0) return 0.0;
    return speedMs * 3.6; // m/s → km/h
  }

  /// Whether the current speed exceeds the speed gate threshold.
  bool isAboveSpeedGate(Position position) {
    return speedKmh(position) > AppConfig.speedGateKmh;
  }

  // ── H3 Cell Computation ─────────────────────

  /// The key for the place these coordinates are in.
  ///
  /// This must match what the server does: round the latitude and longitude
  /// to 3 decimal places, which is about 100 metres. Everything inside the
  /// same 100-metre square gets the same key, which is how the server counts
  /// complaints for one spot.
  ///
  /// Only used to fill in the temporary pin we draw before the server
  /// replies. Every real key comes from the server.
  String getSpotKey(double lat, double lng) {
    return '${lat.toStringAsFixed(3)},${lng.toStringAsFixed(3)}';
  }

  // ── Distance & Bearing ──────────────────────

  /// Distance in meters between two points.
  double distanceBetween(
      double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.distanceBetween(lat1, lng1, lat2, lng2);
  }

  /// Bearing in degrees from point 1 to point 2.
  double bearingBetween(
      double lat1, double lng1, double lat2, double lng2) {
    return Geolocator.bearingBetween(lat1, lng1, lat2, lng2);
  }

  /// Whether the bearing to a hazard is within the approach tolerance
  /// of the device's current heading.
  bool isOnApproach({
    required double currentHeading,
    required double bearingToHazard,
    double toleranceDegrees = AppConfig.approachAlertBearingTolerance,
  }) {
    double diff = (bearingToHazard - currentHeading).abs();
    if (diff > 180) diff = 360 - diff;
    return diff <= toleranceDegrees;
  }
}

