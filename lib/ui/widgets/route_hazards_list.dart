import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/hazard_provider.dart';

class RouteHazardsList extends ConsumerWidget {
  const RouteHazardsList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hazardState = ref.watch(hazardProvider);
    final hazards = hazardState.hazards.values.toList();
    
    // Sort by type or confirmations? Let's just list them
    
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.4),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.divider)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: hazards.isNotEmpty ? AppColors.accent.withValues(alpha: 0.2) : Colors.green.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    hazards.isNotEmpty ? Icons.warning_rounded : Icons.check_circle_rounded,
                    color: hazards.isNotEmpty ? AppColors.accent : Colors.green,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Obstacles on Route',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        hazards.isEmpty
                            ? 'All clear! Have a safe trip.'
                            : '${hazards.length} hazard${hazards.length > 1 ? 's' : ''} detected',
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // List of hazards
          if (hazards.isNotEmpty)
            Flexible(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 200),
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: hazards.length,
                  separatorBuilder: (context, index) => const Divider(
                    color: AppColors.divider,
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    final hazard = hazards[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                      leading: Icon(
                        hazard.hazardType.icon,
                        color: AppColors.accent,
                      ),
                      title: Text(
                        hazard.hazardType.displayName,
                        style: const TextStyle(color: Colors.white, fontSize: 15),
                      ),
                      subtitle: Text(
                        '${hazard.confirmations} confirmation${hazard.confirmations > 1 ? 's' : ''}',
                        style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                      ),
                    );
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
