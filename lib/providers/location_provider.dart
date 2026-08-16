import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../data/services/location_service.dart';

/// Singleton instance of [LocationService].
final locationServiceProvider = Provider<LocationService>((ref) {
  return LocationService();
});

/// Whether location permissions are granted.
final locationPermissionProvider = FutureProvider<bool>((ref) async {
  final locationService = ref.watch(locationServiceProvider);
  return locationService.ensurePermissions();
});

/// Auto-refreshing current position.
///
/// Re-fetches when the provider is first read, then emits updates
/// from the GPS position stream.
final currentPositionProvider =
    StateNotifierProvider<PositionNotifier, AsyncValue<Position>>((ref) {
  final locationService = ref.watch(locationServiceProvider);
  return PositionNotifier(locationService);
});

/// Current speed in km/h derived from the latest GPS position.
final velocityProvider = Provider<double>((ref) {
  final positionAsync = ref.watch(currentPositionProvider);
  final locationService = ref.watch(locationServiceProvider);
  return positionAsync.whenOrNull(
        data: (position) => locationService.speedKmh(position),
      ) ??
      0.0;
});

/// Manages the position stream lifecycle.
class PositionNotifier extends StateNotifier<AsyncValue<Position>> {
  final LocationService _locationService;
  StreamSubscription<Position>? _subscription;

  PositionNotifier(this._locationService) : super(const AsyncValue.loading()) {
    _init();
  }

  Future<void> _init() async {
    try {
      // Ensure permissions are granted first
      final hasPermission = await _locationService.ensurePermissions();
      if (!hasPermission) {
        if (!mounted) return;
        state = AsyncValue.error(
          Exception('Location permissions are required to use this app.'),
          StackTrace.current,
        );
        return;
      }

      // Get initial position
      final position = await _locationService.getCurrentPosition();
      if (!mounted) return;
      state = AsyncValue.data(position);

      // Start listening to position updates
      _subscription = _locationService
          .getPositionStream(distanceFilter: 10)
          .listen(
        (position) {
          if (!mounted) return;
          state = AsyncValue.data(position);
        },
        onError: (error) {
          if (!mounted) return;
          state = AsyncValue.error(error, StackTrace.current);
        },
      );
    } catch (e, st) {
      if (!mounted) return;
      state = AsyncValue.error(e, st);
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}
