import 'hazard_type.dart';

/// A live update pushed by the server over the WebSocket.
///
/// The server sends one of three kinds:
///   hazard_new       — somebody reported something new
///   hazard_confirmed — somebody confirmed an existing hazard
///   hazard_expired   — a hazard's time ran out, remove it from the map
class WsHazardUpdate {
  final String type;
  final WsHazardPayload hazard;

  const WsHazardUpdate({required this.type, required this.hazard});

  factory WsHazardUpdate.fromJson(Map<String, dynamic> json) {
    return WsHazardUpdate(
      type: json['type'] as String,
      hazard: WsHazardPayload.fromJson(json['hazard'] as Map<String, dynamic>),
    );
  }

  bool get isNew => type == 'hazard_new';
  bool get isConfirmed => type == 'hazard_confirmed';
  bool get isExpired => type == 'hazard_expired';
}

/// The hazard details inside a live update.
///
/// An expiry message only carries the id and the type, because that is all
/// the app needs to remove the pin, so every other field has a default.
class WsHazardPayload {
  final String id;
  final HazardType hazardType;
  final double latitude;
  final double longitude;
  final String spotKey;
  final int confirmations;
  final String expiresAt;

  const WsHazardPayload({
    required this.id,
    required this.hazardType,
    required this.latitude,
    required this.longitude,
    required this.spotKey,
    required this.confirmations,
    required this.expiresAt,
  });

  factory WsHazardPayload.fromJson(Map<String, dynamic> json) {
    return WsHazardPayload(
      id: json['id'] as String,
      hazardType: HazardType.fromValue(json['hazard_type'] as String),
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0,
      spotKey: json['spot_key'] as String? ?? '',
      confirmations: json['confirmations'] as int? ?? 1,
      expiresAt: json['expires_at'] as String? ?? '',
    );
  }
}
