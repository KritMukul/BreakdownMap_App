/// Environment configuration for the BreakdownMap app.
///
/// Every value here can be overridden at build/run time without touching
/// code, using `--dart-define-from-file`:
///
///   flutter run --dart-define-from-file=dart_define.json
///
/// `dart_define.json` is gitignored — copy `dart_define.example.json` to
/// create your own. Anything not overridden falls back to the default
/// below, so `flutter run` with no flags still works out of the box.
class AppConfig {
  AppConfig._();

  // ── Server ──────────────────────────────────
  // Defaults point at the deployed backend, so a plain `flutter run` talks
  // to the real server. Override API_HOST to point at a local backend
  // instead, e.g. the Android emulator's host-loopback address 10.0.2.2.
  static const String apiHost = String.fromEnvironment(
    'API_HOST',
    defaultValue: '43.205.4.48',
  );
  static const int apiPort = int.fromEnvironment('API_PORT', defaultValue: 80);

  static const String baseUrl = 'http://$apiHost:$apiPort';
  static const String wsUrl = 'ws://$apiHost:$apiPort/ws';

  // ── API Keys ────────────────────────────────
  // No checked-in fallback, on purpose: a default key committed here is what
  // leaked the previous one. Supply it via
  // --dart-define-from-file=dart_define.json (copy dart_define.example.json).
  // The same key also has to reach the native Android manifest through
  // android/secrets.properties — --dart-define only reaches Dart code.
  static const String googleMapsApiKey = String.fromEnvironment('MAPS_API_KEY');

  /// False when no key was supplied at build time, so startup can fail loudly
  /// instead of rendering a silently blank map.
  static bool get hasMapsApiKey => googleMapsApiKey.isNotEmpty;

  // ── Spatial thresholds ──────────────────────
  static const double approachAlertMeters = 300.0;
  static const double approachAlertBearingTolerance = 45.0; // ±degrees
  static const Duration approachAlertCooldown = Duration(minutes: 5);

  // ── Speed gate ──────────────────────────────
  static const double speedGateKmh = 80.0;

  // ── Nearby fetch ────────────────────────────
  static const double defaultNearbyRadiusMeters = 5000.0;

  // ── WebSocket reconnect ─────────────────────
  static const Duration wsReconnectBaseDelay = Duration(seconds: 2);
  static const Duration wsReconnectMaxDelay = Duration(seconds: 30);

  // ── Map defaults ────────────────────────────
  static const double defaultMapZoom = 15.0;
}
