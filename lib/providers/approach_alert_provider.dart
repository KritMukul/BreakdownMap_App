import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import '../core/config/app_config.dart';
import '../data/models/hazard_report.dart';
import '../data/services/location_service.dart';
import 'hazard_provider.dart';
import 'location_provider.dart';

/// Active approach alert, if any.
///
/// This is the hazard currently triggering the 300m proximity alert.
final approachAlertProvider =
    StateNotifierProvider<ApproachAlertNotifier, ApproachAlert?>((ref) {
  final locationService = ref.watch(locationServiceProvider);
  return ApproachAlertNotifier(ref, locationService);
});

/// Represents an active approach alert.
class ApproachAlert {
  final HazardReport hazard;
  final double distanceMeters;

  const ApproachAlert({
    required this.hazard,
    required this.distanceMeters,
  });
}

/// Client-side approach alert logic.
///
/// As specified in the system design — no server round-trip needed.
/// Watches the user's position and nearby hazards. When distance
/// to any hazard drops below 300m on the current heading, triggers
/// the alert.
class ApproachAlertNotifier extends StateNotifier<ApproachAlert?> {
  final Ref _ref;
  final LocationService _locationService;

  /// Cooldown tracker: hazard ID → last alert time.
  final Map<String, DateTime> _cooldowns = {};

  Timer? _checkTimer;

  ApproachAlertNotifier(this._ref, this._locationService) : super(null) {
    // Check proximity every 2 seconds when position is available
    _checkTimer = Timer.periodic(
      const Duration(seconds: 2),
      (_) => _checkProximity(),
    );
  }

  void _checkProximity() {
    final positionAsync = _ref.read(currentPositionProvider);
    final hazards = _ref.read(activeHazardsProvider);

    positionAsync.whenData((position) {
      _evaluateHazards(position, hazards);
    });
  }

  void _evaluateHazards(Position position, List<HazardReport> hazards) {
    if (hazards.isEmpty) {
      state = null;
      return;
    }

    HazardReport? closest;
    double closestDistance = double.infinity;

    for (final hazard in hazards) {
      // Skip if on cooldown
      final lastAlert = _cooldowns[hazard.id];
      if (lastAlert != null &&
          DateTime.now().difference(lastAlert) <
              AppConfig.approachAlertCooldown) {
        continue;
      }

      final distance = _locationService.distanceBetween(
        position.latitude,
        position.longitude,
        hazard.latitude,
        hazard.longitude,
      );

      // Only alert if within threshold
      if (distance > AppConfig.approachAlertMeters) continue;

      // Check if the hazard is on our approach bearing
      final bearing = _locationService.bearingBetween(
        position.latitude,
        position.longitude,
        hazard.latitude,
        hazard.longitude,
      );

      final heading = position.heading;
      if (heading >= 0 &&
          !_locationService.isOnApproach(
            currentHeading: heading,
            bearingToHazard: bearing,
          )) {
        continue;
      }

      if (distance < closestDistance) {
        closestDistance = distance;
        closest = hazard;
      }
    }

    if (closest != null) {
      _cooldowns[closest.id] = DateTime.now();
      state = ApproachAlert(
        hazard: closest,
        distanceMeters: closestDistance,
      );
    } else {
      state = null;
    }
  }

  /// Dismiss the current alert.
  void dismiss() {
    state = null;
  }

  @override
  void dispose() {
    _checkTimer?.cancel();
    super.dispose();
  }
}
