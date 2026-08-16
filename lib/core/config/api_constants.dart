/// The addresses of everything on our backend server.
///
/// Keeping them here means a route only has to be changed in one place if
/// the backend ever renames it.
class ApiConstants {
  ApiConstants._(); // stops anyone creating one of these by mistake

  // ── Reports ─────────────────────────────────
  static const String createReport = '/v1/reports';
  static const String nearbyReports = '/v1/reports/nearby';
  static const String routeReports = '/v1/reports/route';

  // ── User ────────────────────────────────────
  static const String userProfile = '/v1/users/me';

  // ── Server status ───────────────────────────
  static const String health = '/health';
}
