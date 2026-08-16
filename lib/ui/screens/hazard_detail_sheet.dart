import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/hazard_report.dart';
import '../../providers/hazard_provider.dart';
import '../../providers/location_provider.dart';

/// Bottom sheet showing detailed hazard information.
///
/// Appears when a marker is tapped. Shows hazard type, confirmation count,
/// time remaining, and action buttons (confirm / gone).
class HazardDetailSheet extends ConsumerWidget {
  final HazardReport hazard;

  const HazardDetailSheet({super.key, required this.hazard});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeRemaining = hazard.timeRemaining;
    final locationService = ref.watch(locationServiceProvider);
    final positionAsync = ref.watch(currentPositionProvider);

    // Calculate distance from user
    String? distanceText;
    positionAsync.whenData((pos) {
      final distance = locationService.distanceBetween(
        pos.latitude,
        pos.longitude,
        hazard.latitude,
        hazard.longitude,
      );
      if (distance < 1000) {
        distanceText = '${distance.round()}m away';
      } else {
        distanceText = '${(distance / 1000).toStringAsFixed(1)}km away';
      }
    });

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textMuted,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),

          // Header row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                // Hazard type icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: hazard.hazardType.overlayColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hazard.hazardType.color.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Icon(
                    hazard.hazardType.icon,
                    color: hazard.hazardType.color,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hazard.hazardType.displayName,
                        style:
                            Theme.of(context).textTheme.titleLarge?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                      ),
                      const SizedBox(height: 4),
                      if (distanceText != null)
                        Text(
                          distanceText!,
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                        ),
                    ],
                  ),
                ),
                // Confirmation badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.divider, width: 0.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.people_rounded,
                        size: 16,
                        color: AppColors.accent,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${hazard.confirmations}',
                        style:
                            Theme.of(context).textTheme.labelLarge?.copyWith(
                                  color: AppColors.textPrimary,
                                ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Info cards row
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Row(
              children: [
                // Time remaining
                Expanded(
                  child: _InfoCard(
                    icon: Icons.timer_outlined,
                    label: 'Expires in',
                    value: _formatDuration(timeRemaining),
                    color: timeRemaining != null &&
                            timeRemaining.inMinutes < 30
                        ? AppColors.warning
                        : AppColors.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                // Municipality
                Expanded(
                  child: _InfoCard(
                    icon: Icons.location_city_rounded,
                    label: 'Area',
                    value: hazard.municipality ?? 'Unknown',
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // Action button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final notifier = ref.read(hazardProvider.notifier);
                  await notifier.reportHazard(
                    hazardType: hazard.hazardType,
                    latitude: hazard.latitude,
                    longitude: hazard.longitude,
                  );
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Hazard confirmed!'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.check_circle_rounded, size: 20),
                label: const Text('Still there'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
              ),
            ),
          ),

          SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
        ],
      ),
    );
  }

  String _formatDuration(Duration? duration) {
    if (duration == null) return 'Unknown';
    if (duration == Duration.zero) return 'Expired';
    if (duration.inHours > 0) {
      return '${duration.inHours}h ${duration.inMinutes % 60}m';
    }
    return '${duration.inMinutes}m';
  }
}

class _InfoCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _InfoCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: AppColors.textMuted),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.textMuted,
                    ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w600,
                ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
