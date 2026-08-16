import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';

/// The five hazard types supported by BreakdownMap.
///
/// These match the backend enum in `types/index.ts` exactly.
/// Each type carries its own display metadata — color, icon, TTL label.
enum HazardType {
  pothole('pothole'),
  debris('debris'),
  breakdown('breakdown'),
  flooding('flooding'),
  roughShoulder('rough_shoulder');

  const HazardType(this.value);

  /// The text used for this type in the JSON sent to and from the server.
  final String value;

  /// Finds the type matching a string from the server, for example
  /// "rough_shoulder". Falls back to pothole if the server ever sends
  /// something this version of the app does not know about, so an unknown
  /// value cannot crash the map.
  static HazardType fromValue(String value) {
    return HazardType.values.firstWhere(
      (type) => type.value == value,
      orElse: () => HazardType.pothole,
    );
  }

  /// Human-readable label for UI display.
  String get displayName {
    switch (this) {
      case HazardType.pothole:
        return 'Pothole';
      case HazardType.debris:
        return 'Debris';
      case HazardType.breakdown:
        return 'Breakdown';
      case HazardType.flooding:
        return 'Flooding';
      case HazardType.roughShoulder:
        return 'Rough Shoulder';
    }
  }

  /// Primary color for this hazard type.
  Color get color {
    switch (this) {
      case HazardType.pothole:
        return AppColors.pothole;
      case HazardType.debris:
        return AppColors.debris;
      case HazardType.breakdown:
        return AppColors.breakdown;
      case HazardType.flooding:
        return AppColors.flooding;
      case HazardType.roughShoulder:
        return AppColors.roughShoulder;
    }
  }

  /// Semi-transparent overlay variant for map markers.
  Color get overlayColor {
    switch (this) {
      case HazardType.pothole:
        return AppColors.potholeOverlay;
      case HazardType.debris:
        return AppColors.debrisOverlay;
      case HazardType.breakdown:
        return AppColors.breakdownOverlay;
      case HazardType.flooding:
        return AppColors.floodingOverlay;
      case HazardType.roughShoulder:
        return AppColors.roughShoulderOverlay;
    }
  }

  /// Material icon for this hazard type.
  IconData get icon {
    switch (this) {
      case HazardType.pothole:
        return Icons.circle_outlined; // crater-like
      case HazardType.debris:
        return Icons.warning_amber_rounded;
      case HazardType.breakdown:
        return Icons.car_crash_rounded;
      case HazardType.flooding:
        return Icons.water_rounded;
      case HazardType.roughShoulder:
        return Icons.terrain_rounded;
    }
  }

  /// Short description shown in alert banners.
  String get alertLabel {
    switch (this) {
      case HazardType.pothole:
        return 'Pothole ahead';
      case HazardType.debris:
        return 'Debris on road';
      case HazardType.breakdown:
        return 'Vehicle breakdown';
      case HazardType.flooding:
        return 'Flooding ahead';
      case HazardType.roughShoulder:
        return 'Rough shoulder';
    }
  }
}

/// Whether a hazard is still shown on the map.
///
/// active  — currently on the map
/// expired — its time ran out and nobody confirmed it again
/// fixed   — the municipality repaired it
enum HazardStatus {
  active('active'),
  expired('expired'),
  fixed('fixed');

  const HazardStatus(this.value);

  final String value;

  static HazardStatus fromValue(String value) {
    return HazardStatus.values.firstWhere(
      (status) => status.value == value,
      orElse: () => HazardStatus.active,
    );
  }
}
