/// Environment configuration for the BreakdownMap app.
///
/// In production, these values would come from environment variables
/// or a remote config service. For dev, they default to the Android
/// emulator's host-loopback address.
class AppConfig {
  AppConfig._();

  // ── Server ──────────────────────────────────
  static const String _devHost = '43.205.4.48'; // Android emulator → host
  static const int _devPort = 80;

  static const String baseUrl = 'http://$_devHost:$_devPort';
  static const String wsUrl = 'ws://$_devHost:$_devPort/ws';

  // ── API Keys ────────────────────────────────
  // TODO: Replace with your actual Google Maps API Key (ensure Places & Directions APIs are enabled)
  static const String googleMapsApiKey =
      'REDACTED-LEAKED-KEY';

  // ── Spatial thresholds ──────────────────────
  static const double approachAlertMeters = 300.0;
  static const double approachAlertBearingTolerance = 45.0; // ±degrees
  static const Duration approachAlertCooldown = Duration(minutes: 5);

  // ── Speed gate ──────────────────────────────
  static const double speedGateKmh = 80.0;

  // ── Nearby fetch ────────────────────────────
  static const double defaultNearbyRadiusMeters = 5000.0;

  // ── H3 resolutions (match backend) ─────────
  static const int h3ResolutionCity = 7;
  static const int h3ResolutionDistrict = 9;
  static const int h3ResolutionStreet = 11;

  // ── WebSocket reconnect ─────────────────────
  static const Duration wsReconnectBaseDelay = Duration(seconds: 2);
  static const Duration wsReconnectMaxDelay = Duration(seconds: 30);

  // ── Map defaults ────────────────────────────
  static const double defaultMapZoom = 15.0;
  static const double clusterZoomThreshold = 16.0;
}
