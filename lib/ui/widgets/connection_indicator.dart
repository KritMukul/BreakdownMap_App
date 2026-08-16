import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/theme/app_colors.dart';
import '../../providers/websocket_provider.dart';

/// Subtle dot/spinner showing WebSocket connection status.
///
/// - Connected: green dot
/// - Reconnecting: amber spinner
/// - Disconnected: red dot
class ConnectionIndicator extends ConsumerWidget {
  const ConnectionIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectionState = ref.watch(isWebsocketConnectedProvider);

    return connectionState.when(
      data: (isConnected) => _buildIndicator(
        context,
        isConnected: isConnected,
      ),
      loading: () => _buildIndicator(context, isLoading: true),
      error: (_, _) => _buildIndicator(context, isConnected: false),
    );
  }

  Widget _buildIndicator(
    BuildContext context, {
    bool isConnected = false,
    bool isLoading = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider, width: 0.5),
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
          if (isLoading)
            SizedBox(
              width: 10,
              height: 10,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: AppColors.warning,
              ),
            )
          else
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isConnected ? AppColors.success : AppColors.error,
                boxShadow: [
                  BoxShadow(
                    color: (isConnected ? AppColors.success : AppColors.error)
                        .withValues(alpha: 0.5),
                    blurRadius: 4,
                    spreadRadius: 1,
                  ),
                ],
              ),
            ),
          const SizedBox(width: 6),
          Text(
            isLoading
                ? 'Connecting'
                : isConnected
                    ? 'Live'
                    : 'Offline',
            style: TextStyle(
              color: isLoading
                  ? AppColors.warning
                  : isConnected
                      ? AppColors.success
                      : AppColors.error,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
