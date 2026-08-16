import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import '../../core/config/app_config.dart';
import '../../core/config/api_constants.dart';
import '../models/hazard_report.dart';
import '../models/hazard_type.dart';
import '../models/nearby_response.dart';
import '../../providers/user_stats_provider.dart';

/// Talks to our own backend server.
///
/// Every request needs proof of who we are, so each one carries the Firebase
/// login token in an Authorization header.
class ApiService {
  static const _timeout = Duration(seconds: 10);

  /// Builds the headers for a request, including the login token.
  ///
  /// Firebase refreshes the token by itself when it is close to expiring,
  /// so asking for it fresh before each request is the safe thing to do.
  Future<Map<String, String>> _headers() async {
    final headers = {'Content-Type': 'application/json'};

    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      final token = await user.getIdToken();
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  /// Checks the reply and turns the JSON text into a Dart map.
  ///
  /// Anything outside 200-299 means the server refused, so we throw and let
  /// the screen decide what to show.
  Map<String, dynamic> _readReply(http.Response response) {
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Server said ${response.statusCode}: ${response.body}');
    }

    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  // ── Reports ─────────────────────────────────

  /// Reports a hazard, or confirms one somebody already reported.
  ///
  /// The server decides which: if there is already the same hazard within
  /// 30 metres from the last 15 minutes, it adds a confirmation to that one
  /// instead of putting a second pin on the map.
  Future<HazardReport> createReport({
    required HazardType hazardType,
    required double latitude,
    required double longitude,
  }) async {
    final response = await http
        .post(
          Uri.parse('${AppConfig.baseUrl}${ApiConstants.createReport}'),
          headers: await _headers(),
          body: jsonEncode({
            'hazard_type': hazardType.value,
            'latitude': latitude,
            'longitude': longitude,
          }),
        )
        .timeout(_timeout);

    return HazardReport.fromJson(_readReply(response));
  }

  /// Fetches the hazards around a point, for the map screen.
  Future<NearbyResponse> getNearbyHazards({
    required double latitude,
    required double longitude,
    double radiusMeters = 5000,
  }) async {
    // The values go in the address as ?latitude=..&longitude=..
    final address = Uri.parse(
      '${AppConfig.baseUrl}${ApiConstants.nearbyReports}',
    ).replace(queryParameters: {
      'latitude': '$latitude',
      'longitude': '$longitude',
      'radius_meters': '$radiusMeters',
    });

    final response =
        await http.get(address, headers: await _headers()).timeout(_timeout);

    return NearbyResponse.fromJson(_readReply(response));
  }

  /// Fetches the hazards along a planned journey.
  ///
  /// The route arrives from Google as one compressed string, and the server
  /// unpacks it and works out which hazards are close to it.
  Future<List<HazardReport>> getRouteHazards({
    required String polyline,
    double radiusMeters = 500,
  }) async {
    try {
      final response = await http
          .post(
            Uri.parse('${AppConfig.baseUrl}${ApiConstants.routeReports}'),
            headers: await _headers(),
            body: jsonEncode({
              'polyline': polyline,
              'radius_meters': radiusMeters,
            }),
          )
          .timeout(_timeout);

      final hazards = _readReply(response)['hazards'] as List<dynamic>;

      return hazards
          .map((item) => HazardReport.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Could not fetch route hazards: $e');
      throw Exception('Could not fetch hazards for this route');
    }
  }

  // ── User ────────────────────────────────────

  /// Fetches the user's points, rank and how much they have reported.
  Future<UserStats> fetchUserProfile() async {
    final response = await http
        .get(
          Uri.parse('${AppConfig.baseUrl}${ApiConstants.userProfile}'),
          headers: await _headers(),
        )
        .timeout(_timeout);

    final data = _readReply(response);

    // The server sends the breakdown with text keys like "pothole", so we
    // turn each one back into a HazardType for the profile chart.
    final breakdown = <HazardType, int>{};
    final raw = data['reportBreakdown'] as Map<String, dynamic>? ?? {};

    raw.forEach((key, value) {
      breakdown[HazardType.fromValue(key)] = value as int;
    });

    return UserStats(
      rank: data['rank'] as int,
      reports: data['reports'] as int,
      confirms: data['confirms'] as int,
      points: data['points'] as int,
      reportBreakdown: breakdown,
    );
  }

  /// Asks the server whether it is alive. Used to show the maintenance
  /// screen instead of a broken map when the server is down.
  Future<bool> healthCheck() async {
    try {
      final response = await http
          .get(Uri.parse('${AppConfig.baseUrl}${ApiConstants.health}'))
          .timeout(const Duration(seconds: 5));

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}
