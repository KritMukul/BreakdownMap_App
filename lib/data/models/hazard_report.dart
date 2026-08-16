import 'hazard_type.dart';

/// One hazard on the map, as the server sends it.
///
/// The server sends JSON with names like `hazard_type`, while Dart prefers
/// `hazardType`, so [fromJson] translates between the two by hand.
class HazardReport {
  final String id;
  final HazardType hazardType;
  final HazardStatus status;
  final double latitude;
  final double longitude;

  /// Which place this belongs to. The server works it out by rounding the
  /// coordinates, so everything within about 100 metres shares a key.
  final String spotKey;

  final int confirmations;
  final String? municipality;
  final String createdAt;
  final String expiresAt;

  /// True when the server merged this into an existing report instead of
  /// creating a new one, because somebody had already reported it here.
  final bool isConfirmation;

  const HazardReport({
    required this.id,
    required this.hazardType,
    required this.status,
    required this.latitude,
    required this.longitude,
    required this.spotKey,
    required this.confirmations,
    this.municipality,
    required this.createdAt,
    required this.expiresAt,
    this.isConfirmation = false,
  });

  /// Builds a report from the JSON the server sends.
  factory HazardReport.fromJson(Map<String, dynamic> json) {
    return HazardReport(
      id: json['id'] as String,
      hazardType: HazardType.fromValue(json['hazard_type'] as String),
      status: HazardStatus.fromValue(json['status'] as String),

      // The server may send whole numbers for coordinates, which Dart reads
      // as int, so we convert rather than casting straight to double.
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),

      spotKey: json['spot_key'] as String? ?? '',
      confirmations: json['confirmations'] as int? ?? 1,
      municipality: json['municipality'] as String?,
      createdAt: json['created_at'] as String,
      expiresAt: json['expires_at'] as String,
      isConfirmation: json['is_confirmation'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'hazard_type': hazardType.value,
      'status': status.value,
      'latitude': latitude,
      'longitude': longitude,
      'spot_key': spotKey,
      'confirmations': confirmations,
      'municipality': municipality,
      'created_at': createdAt,
      'expires_at': expiresAt,
      'is_confirmation': isConfirmation,
    };
  }

  /// How long before this hazard disappears from the map.
  Duration? get timeRemaining {
    final expires = DateTime.tryParse(expiresAt);
    if (expires == null) return null;

    final remaining = expires.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  /// A temporary report shown on the map straight away, before the server
  /// has replied. It makes the app feel instant. If the request fails we
  /// remove it again.
  factory HazardReport.optimistic({
    required String id,
    required HazardType hazardType,
    required double latitude,
    required double longitude,
    required String spotKey,
  }) {
    return HazardReport(
      id: id,
      hazardType: hazardType,
      status: HazardStatus.active,
      latitude: latitude,
      longitude: longitude,
      spotKey: spotKey,
      confirmations: 1,
      createdAt: DateTime.now().toIso8601String(),
      expiresAt: DateTime.now().add(const Duration(hours: 4)).toIso8601String(),
      isConfirmation: false,
    );
  }

  /// Makes a copy with some fields changed. Used because the fields are
  /// final, so a report cannot be edited once it is made.
  HazardReport copyWith({
    String? id,
    HazardType? hazardType,
    HazardStatus? status,
    double? latitude,
    double? longitude,
    String? spotKey,
    int? confirmations,
    String? municipality,
    String? createdAt,
    String? expiresAt,
    bool? isConfirmation,
  }) {
    return HazardReport(
      id: id ?? this.id,
      hazardType: hazardType ?? this.hazardType,
      status: status ?? this.status,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
      spotKey: spotKey ?? this.spotKey,
      confirmations: confirmations ?? this.confirmations,
      municipality: municipality ?? this.municipality,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isConfirmation: isConfirmation ?? this.isConfirmation,
    );
  }
}
