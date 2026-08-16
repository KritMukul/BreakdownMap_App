import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/hazard_type.dart';
import '../../data/models/hazard_report.dart';
import '../../providers/approach_alert_provider.dart';
import '../../providers/hazard_provider.dart';
import '../../providers/location_provider.dart';
import '../../providers/websocket_provider.dart';
import '../widgets/approach_alert_banner.dart';
import '../widgets/connection_indicator.dart';
import '../widgets/hazard_report_sheet.dart';
import '../widgets/route_search_overlay.dart';
import '../widgets/route_hazards_list.dart';
import '../widgets/speed_chip.dart';
import 'hazard_detail_sheet.dart';

/// The core map screen — full-screen Google Map with hazard markers,
/// report FAB, speed indicator, approach alerts, and WebSocket status.
class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  GoogleMapController? _mapController;
  bool _initialPositionSet = false;
  List<LatLng> _routePoints = [];

  // Google Maps dark mode style
  static const String _darkMapStyle = '''
  [
    {"elementType": "geometry", "stylers": [{"color": "#1d2c4d"}]},
    {"elementType": "labels.text.fill", "stylers": [{"color": "#8ec3b9"}]},
    {"elementType": "labels.text.stroke", "stylers": [{"color": "#1a3646"}]},
    {"featureType": "administrative.country", "elementType": "geometry.stroke", "stylers": [{"color": "#4b6878"}]},
    {"featureType": "administrative.land_parcel", "elementType": "labels.text.fill", "stylers": [{"color": "#64779e"}]},
    {"featureType": "administrative.province", "elementType": "geometry.stroke", "stylers": [{"color": "#4b6878"}]},
    {"featureType": "landscape.man_made", "elementType": "geometry.stroke", "stylers": [{"color": "#334e87"}]},
    {"featureType": "landscape.natural", "elementType": "geometry", "stylers": [{"color": "#023e58"}]},
    {"featureType": "poi", "elementType": "geometry", "stylers": [{"color": "#283d6a"}]},
    {"featureType": "poi", "elementType": "labels.text.fill", "stylers": [{"color": "#6f9ba5"}]},
    {"featureType": "poi", "elementType": "labels.text.stroke", "stylers": [{"color": "#1d2c4d"}]},
    {"featureType": "poi.park", "elementType": "geometry.fill", "stylers": [{"color": "#023e58"}]},
    {"featureType": "poi.park", "elementType": "labels.text.fill", "stylers": [{"color": "#3C7680"}]},
    {"featureType": "road", "elementType": "geometry", "stylers": [{"color": "#304a7d"}]},
    {"featureType": "road", "elementType": "labels.text.fill", "stylers": [{"color": "#98a5be"}]},
    {"featureType": "road", "elementType": "labels.text.stroke", "stylers": [{"color": "#1d2c4d"}]},
    {"featureType": "road.highway", "elementType": "geometry", "stylers": [{"color": "#2c6675"}]},
    {"featureType": "road.highway", "elementType": "geometry.stroke", "stylers": [{"color": "#255763"}]},
    {"featureType": "road.highway", "elementType": "labels.text.fill", "stylers": [{"color": "#b0d5ce"}]},
    {"featureType": "road.highway", "elementType": "labels.text.stroke", "stylers": [{"color": "#023e58"}]},
    {"featureType": "transit", "elementType": "labels.text.fill", "stylers": [{"color": "#98a5be"}]},
    {"featureType": "transit", "elementType": "labels.text.stroke", "stylers": [{"color": "#1d2c4d"}]},
    {"featureType": "transit.line", "elementType": "geometry.fill", "stylers": [{"color": "#283d6a"}]},
    {"featureType": "transit.station", "elementType": "geometry", "stylers": [{"color": "#3a4762"}]},
    {"featureType": "water", "elementType": "geometry", "stylers": [{"color": "#0e1626"}]},
    {"featureType": "water", "elementType": "labels.text.fill", "stylers": [{"color": "#4e6d70"}]}
  ]
  ''';

  @override
  void initState() {
    super.initState();
    // Initialize WebSocket manager
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(websocketManagerProvider);
    });
  }

  @override
  void dispose() {
    _mapController?.dispose();
    super.dispose();
  }

  /// Build markers from hazard state.
  Set<Marker> _buildMarkers(List<HazardReport> hazards) {
    return hazards.map((hazard) {
      return Marker(
        markerId: MarkerId(hazard.id),
        position: LatLng(hazard.latitude, hazard.longitude),
        icon: BitmapDescriptor.defaultMarkerWithHue(
          _hazardHue(hazard.hazardType),
        ),
        infoWindow: InfoWindow(
          title: hazard.hazardType.displayName,
          snippet:
              '${hazard.confirmations} confirmation${hazard.confirmations > 1 ? 's' : ''}',
        ),
        onTap: () => _showHazardDetail(hazard),
      );
    }).toSet();
  }

  /// Map hazard type to marker hue.
  double _hazardHue(HazardType hazardType) {
    switch (hazardType) {
      case HazardType.pothole:
        return BitmapDescriptor.hueOrange;
      case HazardType.debris:
        return BitmapDescriptor.hueRed;
      case HazardType.breakdown:
        return BitmapDescriptor.hueRose;
      case HazardType.flooding:
        return BitmapDescriptor.hueAzure;
      case HazardType.roughShoulder:
        return BitmapDescriptor.hueViolet;
    }
  }

  void _showHazardDetail(HazardReport hazard) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => HazardDetailSheet(hazard: hazard),
    );
  }

  void _showReportSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const HazardReportSheet(),
    );
  }

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  void _onRouteSelected(String polyline, List<LatLng> points) {
    setState(() {
      _routePoints = points;
    });
    ref.read(hazardProvider.notifier).fetchRoute(polyline);

    // Zoom to fit the route
    if (points.isNotEmpty && _mapController != null) {
      double minLat = points[0].latitude;
      double maxLat = points[0].latitude;
      double minLng = points[0].longitude;
      double maxLng = points[0].longitude;

      for (var p in points) {
        if (p.latitude < minLat) minLat = p.latitude;
        if (p.latitude > maxLat) maxLat = p.latitude;
        if (p.longitude < minLng) minLng = p.longitude;
        if (p.longitude > maxLng) maxLng = p.longitude;
      }

      _mapController!.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          50.0, // padding
        ),
      );
    }
  }

  void _onClearRoute() {
    setState(() {
      _routePoints = [];
    });
    // Re-fetch nearby hazards
    final pos = ref.read(currentPositionProvider).valueOrNull;
    if (pos != null) {
      ref.read(hazardProvider.notifier).fetchNearby(pos.latitude, pos.longitude);
      
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(pos.latitude, pos.longitude),
          AppConfig.defaultMapZoom,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final position = ref.watch(currentPositionProvider);
    final hazards = ref.watch(activeHazardsProvider);
    final approachAlert = ref.watch(approachAlertProvider);
    final velocity = ref.watch(velocityProvider);

    // Move camera to initial position
    position.whenData((pos) {
      if (!_initialPositionSet && _mapController != null) {
        _initialPositionSet = true;
        
        // Defer side-effects to avoid modifying providers during build phase
        Future.microtask(() {
          _mapController!.animateCamera(
            CameraUpdate.newLatLngZoom(
              LatLng(pos.latitude, pos.longitude),
              AppConfig.defaultMapZoom,
            ),
          );
          // Fetch nearby hazards on first position
          ref.read(hazardProvider.notifier).fetchNearby(
                pos.latitude,
                pos.longitude,
              );
        });
      }
    });

    return Scaffold(
      body: Stack(
        children: [
          // ── Google Map ──────────────────────────
          GoogleMap(
            onMapCreated: _onMapCreated,
            style: _darkMapStyle,
            initialCameraPosition: const CameraPosition(
              target: LatLng(19.0760, 72.8777), // Mumbai default
              zoom: AppConfig.defaultMapZoom,
            ),
            myLocationEnabled: true,
            myLocationButtonEnabled: false,
            zoomControlsEnabled: false,
            mapToolbarEnabled: false,
            compassEnabled: false,
            markers: _buildMarkers(hazards),
            polylines: _routePoints.isNotEmpty
                ? {
                    Polyline(
                      polylineId: const PolylineId('route'),
                      points: _routePoints,
                      color: AppColors.accent,
                      width: 5,
                      jointType: JointType.round,
                      startCap: Cap.roundCap,
                      endCap: Cap.roundCap,
                    )
                  }
                : {},
          ),

          // ── Top-left: Connection indicator ─────
          Positioned(
            top: MediaQuery.of(context).padding.top + 130, // Below search
            left: 16,
            child: const ConnectionIndicator(),
          ),

          // ── Top-right: Speed chip ──────────────
          if (velocity > 0)
            Positioned(
              top: MediaQuery.of(context).padding.top + 130, // Below search
              right: 16,
              child: SpeedChip(speedKmh: velocity),
            ),

          // ── Top: Approach alert banner ─────────
          if (approachAlert != null)
            Positioned(
              top: MediaQuery.of(context).padding.top + 180, // Below Live indicator
              left: 16,
              right: 16,
              child: ApproachAlertBanner(
                alert: approachAlert,
                onDismiss: () =>
                    ref.read(approachAlertProvider.notifier).dismiss(),
              ),
            ),

          // ── Bottom-right: My location button ───
          Positioned(
            bottom: 140,
            right: 16,
            child: _buildCircleButton(
              icon: Icons.my_location_rounded,
              onTap: () {
                position.whenData((pos) {
                  _mapController?.animateCamera(
                    CameraUpdate.newLatLngZoom(
                      LatLng(pos.latitude, pos.longitude),
                      AppConfig.defaultMapZoom,
                    ),
                  );
                });
              },
            ),
          ),

          // ── Bottom-right: Refresh button ───────
          Positioned(
            bottom: 200,
            right: 16,
            child: _buildCircleButton(
              icon: Icons.refresh_rounded,
              onTap: () {
                position.whenData((pos) {
                  ref.read(hazardProvider.notifier).fetchNearby(
                        pos.latitude,
                        pos.longitude,
                      );
                });
              },
            ),
          ),

          // ── Loading indicator ──────────────────
          if (ref.watch(hazardProvider).isLoading)
            Positioned(
              bottom: 260,
              right: 24,
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.accent,
                ),
              ),
            ),

          // ── Bottom: Route Hazards List ─────────
          if (_routePoints.isNotEmpty)
            const Positioned(
              bottom: 32,
              left: 0,
              right: 0,
              child: RouteHazardsList(),
            ),

          // ── Top: Route Search Overlay (Highest Priority) ──
          Positioned(
            top: MediaQuery.of(context).padding.top + 12,
            left: 0,
            right: 0,
            child: RouteSearchOverlay(
              onRouteSelected: _onRouteSelected,
              onClearRoute: _onClearRoute,
            ),
          ),
        ],
      ),

      // ── Report FAB ─────────────────────────────
      floatingActionButton: _routePoints.isEmpty
          ? FloatingActionButton.extended(
              onPressed: _showReportSheet,
              icon: const Icon(Icons.add_location_alt_rounded),
              label: const Text('Report'),
              heroTag: 'report_fab',
            )
          : null,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.surfaceElevated,
      elevation: 4,
      shape: const CircleBorder(
        side: BorderSide(color: AppColors.divider, width: 0.5),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Icon(
            icon,
            color: AppColors.textPrimary,
            size: 22,
          ),
        ),
      ),
    );
  }
}
