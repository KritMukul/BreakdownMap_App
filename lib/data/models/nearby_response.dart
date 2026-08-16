import 'hazard_report.dart';

/// What the server sends back from GET /v1/reports/nearby.
class NearbyResponse {
  final List<HazardReport> hazards;
  final int count;
  final NearbyCenter center;
  final double radiusMeters;

  const NearbyResponse({
    required this.hazards,
    required this.count,
    required this.center,
    required this.radiusMeters,
  });

  factory NearbyResponse.fromJson(Map<String, dynamic> json) {
    // 'hazards' arrives as a plain List, so each item has to be turned into
    // a HazardReport one at a time.
    final list = json['hazards'] as List<dynamic>? ?? [];

    return NearbyResponse(
      hazards: list
          .map((item) => HazardReport.fromJson(item as Map<String, dynamic>))
          .toList(),
      count: json['count'] as int? ?? list.length,
      center: NearbyCenter.fromJson(
        json['center'] as Map<String, dynamic>? ?? const {},
      ),
      radiusMeters: (json['radius_meters'] as num?)?.toDouble() ?? 5000,
    );
  }
}

/// The point the search was made around.
class NearbyCenter {
  final double latitude;
  final double longitude;

  const NearbyCenter({required this.latitude, required this.longitude});

  factory NearbyCenter.fromJson(Map<String, dynamic> json) {
    return NearbyCenter(
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
    );
  }
}
