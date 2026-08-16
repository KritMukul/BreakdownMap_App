import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../core/theme/app_colors.dart';
import '../../data/services/routing_service.dart';
import '../../providers/location_provider.dart';

class RouteSearchOverlay extends ConsumerStatefulWidget {
  final Function(String polyline, List<LatLng> points) onRouteSelected;
  final VoidCallback onClearRoute;

  const RouteSearchOverlay({
    super.key,
    required this.onRouteSelected,
    required this.onClearRoute,
  });

  @override
  ConsumerState<RouteSearchOverlay> createState() => _RouteSearchOverlayState();
}

class _RouteSearchOverlayState extends ConsumerState<RouteSearchOverlay> {
  final TextEditingController _startController = TextEditingController();
  final TextEditingController _destController = TextEditingController();
  final FocusNode _startFocus = FocusNode();
  final FocusNode _destFocus = FocusNode();

  Timer? _debounce;
  List<PlacePrediction> _predictions = [];
  bool _isLoading = false;
  bool _routeActive = false;

  PlacePrediction? _startPlace;
  PlacePrediction? _destPlace;
  
  // Track which field is actively searching
  bool _isSearchingStart = false;

  void _onSearchChanged(String query, {required bool isStart}) {
    _isSearchingStart = isStart;
    
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () async {
      if (query.isEmpty) {
        setState(() {
          _predictions = [];
          if (isStart) {
            _startPlace = null;
          } else {
            _destPlace = null;
          }
        });
        return;
      }
      
      final currentPos = ref.read(currentPositionProvider).valueOrNull;
      if (currentPos == null) return;
      
      final routingService = ref.read(routingServiceProvider);
      final results = await routingService.searchPlaces(
        query,
        LatLng(currentPos.latitude, currentPos.longitude),
      );
      
      if (mounted) {
        setState(() {
          _predictions = results;
        });
      }
    });
  }

  Future<void> _selectPlace(PlacePrediction place) async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isLoading = true;
      _predictions = [];
      if (_isSearchingStart) {
        _startController.text = place.description;
        _startPlace = place;
      } else {
        _destController.text = place.description;
        _destPlace = place;
      }
    });

    // Check if we can route (need destination, and either a start place or current location)
    if (_destPlace == null) {
      setState(() => _isLoading = false);
      if (_isSearchingStart) {
        _destFocus.requestFocus(); // move to destination
      }
      return;
    }

    final routingService = ref.read(routingServiceProvider);
    
    LatLng? originLatLgn;
    if (_startPlace == null) {
      // Use current location
      final currentPos = ref.read(currentPositionProvider).valueOrNull;
      if (currentPos != null) {
        originLatLgn = LatLng(currentPos.latitude, currentPos.longitude);
      }
    } else {
      originLatLgn = await routingService.getPlaceDetails(_startPlace!.placeId);
    }
    
    final destinationLatLng = await routingService.getPlaceDetails(_destPlace!.placeId);

    if (originLatLgn != null && destinationLatLng != null) {
      final polylineStr = await routingService.getRoutePolyline(originLatLgn, destinationLatLng);
      if (polylineStr != null) {
        final points = routingService.decodePolyline(polylineStr);
        widget.onRouteSelected(polylineStr, points);
        setState(() {
          _routeActive = true;
        });
      }
    }

    setState(() => _isLoading = false);
  }

  void _clearRoute() {
    _startController.clear();
    _destController.clear();
    _startPlace = null;
    _destPlace = null;
    setState(() {
      _predictions = [];
      _routeActive = false;
    });
    widget.onClearRoute();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.divider),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              // ── Left side: Dots and connecting line ──
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        color: Colors.blueAccent,
                        shape: BoxShape.circle,
                      ),
                    ),
                    Container(
                      width: 2,
                      height: 36,
                      color: AppColors.divider,
                    ),
                    Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: _routeActive ? AppColors.accent : AppColors.textMuted,
                        shape: BoxShape.rectangle,
                      ),
                    ),
                  ],
                ),
              ),
              
              // ── Middle: Text Fields ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Start Point Field
                    TextField(
                      controller: _startController,
                      focusNode: _startFocus,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                      decoration: const InputDecoration(
                        hintText: 'Starting Point',
                        hintStyle: TextStyle(color: AppColors.textMuted),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: EdgeInsets.symmetric(vertical: 4),
                      ),
                      onChanged: (val) => _onSearchChanged(val, isStart: true),
                      readOnly: _routeActive,
                      onTap: () {
                        if (_startController.text.isNotEmpty) {
                          _startController.selection = TextSelection(
                            baseOffset: 0,
                            extentOffset: _startController.text.length,
                          );
                        }
                      },
                    ),
                    const Divider(color: AppColors.divider, height: 16),
                    // Destination Field
                    TextField(
                      controller: _destController,
                      focusNode: _destFocus,
                      style: const TextStyle(color: Colors.white, fontSize: 16),
                      decoration: InputDecoration(
                        hintText: _routeActive ? 'Navigating...' : 'Where to?',
                        hintStyle: const TextStyle(color: AppColors.textMuted),
                        border: InputBorder.none,
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                      ),
                      onChanged: (val) => _onSearchChanged(val, isStart: false),
                      readOnly: _routeActive,
                    ),
                  ],
                ),
              ),
              
              // ── Right side: Action icons ──
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.accent,
                    ),
                  ),
                )
              else if (_destController.text.isNotEmpty || _startController.text.isNotEmpty || _routeActive)
                IconButton(
                  icon: const Icon(Icons.close_rounded, color: AppColors.textMuted),
                  onPressed: _clearRoute,
                )
              else
                const SizedBox(width: 48), // Padding equivalent to icon button
            ],
          ),
        ),
        if (_predictions.isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 8, left: 16, right: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.divider),
            ),
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.zero,
              itemCount: _predictions.length,
              separatorBuilder: (context, index) => const Divider(
                color: AppColors.divider,
                height: 1,
              ),
              itemBuilder: (context, index) {
                final place = _predictions[index];
                return ListTile(
                  leading: const Icon(Icons.location_on_outlined, color: AppColors.textMuted),
                  title: Text(
                    place.description,
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () => _selectPlace(place),
                );
              },
            ),
          ),
      ],
    );
  }

  @override
  void dispose() {
    _startController.dispose();
    _destController.dispose();
    _startFocus.dispose();
    _destFocus.dispose();
    _debounce?.cancel();
    super.dispose();
  }
}
