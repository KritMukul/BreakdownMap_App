import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/models/hazard_report.dart';
import '../data/models/hazard_type.dart';
import '../data/models/ws_message.dart';
import '../data/services/api_service.dart';
import '../data/services/location_service.dart';
import 'location_provider.dart';
import 'user_stats_provider.dart';
import 'websocket_provider.dart';

/// Singleton instance of [ApiService].
final apiServiceProvider = Provider<ApiService>((ref) {
  return ApiService();
});

/// Central hazard state — merges API-fetched hazards with real-time WebSocket updates.
///
/// This is the single source of truth for what's displayed on the map.
final hazardProvider =
    StateNotifierProvider<HazardNotifier, HazardState>((ref) {
  final apiService = ref.watch(apiServiceProvider);
  final locationService = ref.watch(locationServiceProvider);
  return HazardNotifier(ref, apiService, locationService);
});

/// All active hazards (server-confirmed + optimistic).
final activeHazardsProvider = Provider<List<HazardReport>>((ref) {
  final state = ref.watch(hazardProvider);
  return [...state.hazards.values, ...state.optimisticHazards.values];
});

/// State shape for hazard data.
class HazardState {
  /// Server-confirmed hazards, keyed by ID.
  final Map<String, HazardReport> hazards;

  /// Optimistic (local-only) hazards, keyed by temporary ID.
  final Map<String, HazardReport> optimisticHazards;

  /// Whether we're currently loading from the API.
  final bool isLoading;

  /// Last error, if any.
  final String? error;

  const HazardState({
    this.hazards = const {},
    this.optimisticHazards = const {},
    this.isLoading = false,
    this.error,
  });

  HazardState copyWith({
    Map<String, HazardReport>? hazards,
    Map<String, HazardReport>? optimisticHazards,
    bool? isLoading,
    String? error,
  }) {
    return HazardState(
      hazards: hazards ?? this.hazards,
      optimisticHazards: optimisticHazards ?? this.optimisticHazards,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

/// Manages hazard state — fetching, optimistic updates, WebSocket merging.
class HazardNotifier extends StateNotifier<HazardState> {
  final Ref _ref;
  final ApiService _apiService;
  final LocationService _locationService;
  StreamSubscription<WsHazardUpdate>? _wsSub;

  HazardNotifier(this._ref, this._apiService, this._locationService)
      : super(const HazardState()) {
    // Listen to WebSocket events and merge into state
    _wsSub = _ref.read(websocketEventsProvider).listen(_handleWsEvent);
  }

  /// Fetch nearby hazards from the API.
  Future<void> fetchNearby(double lat, double lng,
      {double radiusMeters = 5000}) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final response = await _apiService.getNearbyHazards(
        latitude: lat,
        longitude: lng,
        radiusMeters: radiusMeters,
      );

      final hazardMap = <String, HazardReport>{};
      for (final hazard in response.hazards) {
        hazardMap[hazard.id] = hazard;
      }

      state = state.copyWith(hazards: hazardMap, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to fetch nearby hazards',
      );
    }
  }

  /// Fetch hazards specifically along a polyline route.
  Future<void> fetchRoute(String polyline, {double radiusMeters = 500}) async {
    // Clear existing hazards so we don't show the global nearby hazards
    // while loading or if the API request fails.
    state = state.copyWith(
      hazards: const {},
      isLoading: true,
      error: null,
    );

    try {
      final hazardsList = await _apiService.getRouteHazards(
        polyline: polyline,
        radiusMeters: radiusMeters,
      );

      final hazardMap = <String, HazardReport>{};
      for (final hazard in hazardsList) {
        hazardMap[hazard.id] = hazard;
      }

      state = state.copyWith(hazards: hazardMap, isLoading: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to fetch route hazards',
      );
    }
  }

  /// Report a new hazard with optimistic UI.
  ///
  /// 1. Creates an optimistic pin immediately (instant UX)
  /// 2. Sends the API request in background
  /// 3. On success: replaces optimistic pin with server pin
  /// 4. On dedup: removes optimistic, updates existing pin
  /// 5. On failure: removes optimistic pin
  Future<HazardReport?> reportHazard({
    required HazardType hazardType,
    required double latitude,
    required double longitude,
  }) async {
    final spotKey = _locationService.getSpotKey(latitude, longitude);
    final tempId = 'optimistic_${DateTime.now().millisecondsSinceEpoch}';

    // Step 1: Optimistic pin
    final optimistic = HazardReport.optimistic(
      id: tempId,
      hazardType: hazardType,
      latitude: latitude,
      longitude: longitude,
      spotKey: spotKey,
    );

    final optimisticMap = Map<String, HazardReport>.from(state.optimisticHazards);
    optimisticMap[tempId] = optimistic;
    state = state.copyWith(optimisticHazards: optimisticMap);

    try {
      // Step 2: API call
      final serverReport = await _apiService.createReport(
        hazardType: hazardType,
        latitude: latitude,
        longitude: longitude,
      );

      // Step 3/4: Remove optimistic, add server-confirmed
      final newOptimistic =
          Map<String, HazardReport>.from(state.optimisticHazards);
      newOptimistic.remove(tempId);

      final newHazards = Map<String, HazardReport>.from(state.hazards);
      newHazards[serverReport.id] = serverReport;

      state = state.copyWith(
        hazards: newHazards,
        optimisticHazards: newOptimistic,
      );

      // The server just gave the user points for this, so the numbers on the
      // profile screen are now out of date. Throwing away the cached value
      // makes it fetch fresh ones the next time the screen is looked at.
      //
      // Without this the profile keeps showing the old points until the app
      // is restarted, because a FutureProvider only runs once and then holds
      // on to its answer.
      _ref.invalidate(userStatsProvider);

      return serverReport;
    } catch (e) {
      // Step 5: Remove optimistic on failure
      final newOptimistic =
          Map<String, HazardReport>.from(state.optimisticHazards);
      newOptimistic.remove(tempId);
      state = state.copyWith(
        optimisticHazards: newOptimistic,
        error: 'Failed to submit report',
      );
      return null;
    }
  }

  /// Handle incoming WebSocket hazard events.
  void _handleWsEvent(WsHazardUpdate event) {
    final newHazards = Map<String, HazardReport>.from(state.hazards);

    if (event.isNew) {
      // New hazard — add to map
      newHazards[event.hazard.id] = HazardReport(
        id: event.hazard.id,
        hazardType: event.hazard.hazardType,
        status: HazardStatus.active,
        latitude: event.hazard.latitude,
        longitude: event.hazard.longitude,
        spotKey: event.hazard.spotKey,
        confirmations: event.hazard.confirmations,
        createdAt: DateTime.now().toIso8601String(),
        expiresAt: event.hazard.expiresAt,
      );
    } else if (event.isConfirmed) {
      // Confirmation — update existing hazard
      final existing = newHazards[event.hazard.id];
      if (existing != null) {
        newHazards[event.hazard.id] = existing.copyWith(
          confirmations: event.hazard.confirmations,
          expiresAt: event.hazard.expiresAt,
        );
      }
    } else if (event.isExpired) {
      // Expired — remove from map
      newHazards.remove(event.hazard.id);
    }

    state = state.copyWith(hazards: newHazards);
  }

  /// Clear the error state.
  void clearError() {
    state = state.copyWith(error: null);
  }

  @override
  void dispose() {
    _wsSub?.cancel();
    super.dispose();
  }
}
