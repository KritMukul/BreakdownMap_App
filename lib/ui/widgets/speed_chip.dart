import 'package:flutter/material.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_colors.dart';

/// Speed indicator chip overlay.
///
/// Shows current GPS velocity in km/h. Changes color when
/// approaching the speed gate threshold (80 km/h).
class SpeedChip extends StatelessWidget {
  final double speedKmh;

  const SpeedChip({super.key, required this.speedKmh});

  @override
  Widget build(BuildContext context) {
    final isNearGate = speedKmh > AppConfig.speedGateKmh * 0.8;
    final isAboveGate = speedKmh > AppConfig.speedGateKmh;

    final color = isAboveGate
        ? AppColors.error
        : isNearGate
            ? AppColors.warning
            : AppColors.textPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAboveGate
              ? AppColors.error.withValues(alpha: 0.5)
              : AppColors.divider,
          width: 0.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.3),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.speed_rounded,
            size: 16,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            '${speedKmh.round()}',
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 2),
          Text(
            'km/h',
            style: TextStyle(
              color: color.withValues(alpha: 0.7),
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
