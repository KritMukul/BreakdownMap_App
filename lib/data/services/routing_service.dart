import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/config/app_config.dart';

final routingServiceProvider = Provider<RoutingService>((ref) {
  return RoutingService();
});

class PlacePrediction {
  final String placeId;
  final String description;

  PlacePrediction({required this.placeId, required this.description});

  factory PlacePrediction.fromJson(Map<String, dynamic> json) {
    return PlacePrediction(
      placeId: json['place_id'],
      description: json['description'],
    );
  }
}

class RoutingService {
  final String _apiKey = AppConfig.googleMapsApiKey;

  /// Calls a Google Maps web service and gives back the decoded JSON.
  ///
  /// Google always replies 200 and puts the real outcome in a "status"
  /// field, so we check that rather than the HTTP code. Returns null if
  /// anything went wrong, and the callers show an empty result.
  Future<Map<String, dynamic>?> _askGoogle(
    String path,
    Map<String, String> options,
  ) async {
    final address = Uri.https('maps.googleapis.com', path, {
      ...options,
      'key': _apiKey,
    });

    final response = await http.get(address).timeout(
          const Duration(seconds: 10),
        );

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    if (data['status'] != 'OK') return null;

    return data;
  }

  Future<List<PlacePrediction>> searchPlaces(String query, LatLng location) async {
    if (query.isEmpty) return [];

    try {
      final data = await _askGoogle('/maps/api/place/autocomplete/json', {
        'input': query,
        'location': '${location.latitude},${location.longitude}',
        'radius': '50000', // prefer results within 50km of the user
      });

      if (data == null) return [];

      final predictions = data['predictions'] as List<dynamic>;
      return predictions
          .map((item) => PlacePrediction.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('Error searching places: $e');
      return [];
    }
  }

  Future<LatLng?> getPlaceDetails(String placeId) async {
    try {
      final data = await _askGoogle('/maps/api/place/details/json', {
        'place_id': placeId,
        'fields': 'geometry', // we only need the coordinates
      });

      if (data == null) return null;

      final location = data['result']['geometry']['location'];
      return LatLng(
        (location['lat'] as num).toDouble(),
        (location['lng'] as num).toDouble(),
      );
    } catch (e) {
      debugPrint('Error getting place details: $e');
      return null;
    }
  }

  Future<String?> getRoutePolyline(LatLng origin, LatLng destination) async {
    try {
      final data = await _askGoogle('/maps/api/directions/json', {
        'origin': '${origin.latitude},${origin.longitude}',
        'destination': '${destination.latitude},${destination.longitude}',
      });

      if (data == null) return null;

      final routes = data['routes'] as List<dynamic>;
      if (routes.isEmpty) return null;

      // The route comes back as one compressed string of coordinates.
      return routes[0]['overview_polyline']['points'] as String;
    } catch (e) {
      debugPrint('Error getting directions: $e');
      return null;
    }
  }

  /// Decodes an encoded polyline string into a list of LatLng.
  /// (Implementation of standard Google Polyline Algorithm)
  List<LatLng> decodePolyline(String encoded) {
    List<LatLng> poly = [];
    int index = 0, len = encoded.length;
    int lat = 0, lng = 0;

    while (index < len) {
      int b, shift = 0, result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlat = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lat += dlat;

      shift = 0;
      result = 0;
      do {
        b = encoded.codeUnitAt(index++) - 63;
        result |= (b & 0x1f) << shift;
        shift += 5;
      } while (b >= 0x20);
      int dlng = ((result & 1) != 0 ? ~(result >> 1) : (result >> 1));
      lng += dlng;

      poly.add(LatLng((lat / 1E5).toDouble(), (lng / 1E5).toDouble()));
    }
    return poly;
  }
}
