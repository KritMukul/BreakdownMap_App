import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../data/models/hazard_type.dart';
import '../../providers/hazard_provider.dart';
import '../../providers/location_provider.dart';

/// Report hazard bottom sheet — the main reporting UI.
///
/// Features:
/// - Speed gate: blocks reporting above 80 km/h in driver mode
/// - Grid of 5 hazard type buttons with icons
/// - Optimistic pin placement on tap
/// - Glassmorphism card design
class HazardReportSheet extends ConsumerStatefulWidget {
  const HazardReportSheet({super.key});

  @override
  ConsumerState<HazardReportSheet> createState() => _HazardReportSheetState();
}

class _HazardReportSheetState extends ConsumerState<HazardReportSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _slideAnimation;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _slideAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _reportHazard(HazardType type) async {
    if (_isSubmitting) return;
    setState(() => _isSubmitting = true);

    final position = ref.read(currentPositionProvider);
    final velocity = ref.read(velocityProvider);

    // Speed gate check
    if (velocity > 80) {
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'For safety, reporting is disabled above 80 km/h while driving. '
              'Pull over or switch to passenger mode.',
            ),
            backgroundColor: AppColors.warning,
            duration: Duration(seconds: 4),
          ),
        );
      }
      return;
    }

    position.whenData((pos) async {
      // Haptic feedback on report
      HapticFeedback.mediumImpact();

      final result = await ref.read(hazardProvider.notifier).reportHazard(
            hazardType: type,
            latitude: pos.latitude,
            longitude: pos.longitude,
          );

      if (!mounted) return;
      Navigator.pop(context);

      if (result != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.isConfirmation
                  ? 'Confirmed existing ${type.displayName.toLowerCase()} report!'
                  : '${type.displayName} reported successfully!',
            ),
            backgroundColor:
                result.isConfirmation ? AppColors.info : AppColors.success,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to submit report. Please try again.'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final velocity = ref.watch(velocityProvider);
    final isSpeedGated = velocity > 80;

    return AnimatedBuilder(
      animation: _slideAnimation,
      builder: (context, child) {
        return FadeTransition(
          opacity: _slideAnimation,
          child: child,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.95),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: const Border(
            top: BorderSide(color: AppColors.divider, width: 0.5),
          ),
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

            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppColors.brandGradient,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_location_alt_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    'Report Hazard',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.textPrimary,
                        ),
                  ),
                ],
              ),
            ),

            if (isSpeedGated) ...[
              const SizedBox(height: 24),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.speed_rounded,
                        color: AppColors.warning,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Reporting disabled at ${velocity.round()} km/h for your safety. '
                          'Pull over to report.',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(color: AppColors.warning),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 20),

            // Hazard type grid
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: _HazardTypeButton(
                          type: HazardType.pothole,
                          onTap: isSpeedGated || _isSubmitting
                              ? null
                              : () => _reportHazard(HazardType.pothole),
                          isDisabled: isSpeedGated,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _HazardTypeButton(
                          type: HazardType.debris,
                          onTap: isSpeedGated || _isSubmitting
                              ? null
                              : () => _reportHazard(HazardType.debris),
                          isDisabled: isSpeedGated,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _HazardTypeButton(
                          type: HazardType.breakdown,
                          onTap: isSpeedGated || _isSubmitting
                              ? null
                              : () => _reportHazard(HazardType.breakdown),
                          isDisabled: isSpeedGated,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _HazardTypeButton(
                          type: HazardType.flooding,
                          onTap: isSpeedGated || _isSubmitting
                              ? null
                              : () => _reportHazard(HazardType.flooding),
                          isDisabled: isSpeedGated,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _HazardTypeButton(
                          type: HazardType.roughShoulder,
                          onTap: isSpeedGated || _isSubmitting
                              ? null
                              : () =>
                                  _reportHazard(HazardType.roughShoulder),
                          isDisabled: isSpeedGated,
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Empty spacer to align grid
                      const Expanded(child: SizedBox()),
                    ],
                  ),
                ],
              ),
            ),

            if (_isSubmitting) ...[
              const SizedBox(height: 16),
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: AppColors.accent,
                ),
              ),
            ],

            SizedBox(height: MediaQuery.of(context).padding.bottom + 24),
          ],
        ),
      ),
    );
  }
}

class _HazardTypeButton extends StatelessWidget {
  final HazardType type;
  final VoidCallback? onTap;
  final bool isDisabled;

  const _HazardTypeButton({
    required this.type,
    this.onTap,
    this.isDisabled = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedOpacity(
          opacity: isDisabled ? 0.4 : 1.0,
          duration: const Duration(milliseconds: 200),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.divider, width: 0.5),
            ),
            child: Column(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: type.overlayColor,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    type.icon,
                    color: type.color,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  type.displayName,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
