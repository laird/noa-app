import 'package:material_ui/material_ui.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/models/hermes_connection_status.dart';

class HermesConnectionBanner extends StatelessWidget {
  const HermesConnectionBanner({
    super.key,
    required this.status,
    this.errorMessage,
  });

  final HermesConnectionStatus status;
  final String? errorMessage;

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      HermesConnectionStatus.connected => AppColors.success,
      HermesConnectionStatus.connecting ||
      HermesConnectionStatus.reconnecting => AppColors.tertiary,
      HermesConnectionStatus.authError => AppColors.accent,
      HermesConnectionStatus.disconnected ||
      HermesConnectionStatus.offline => AppColors.iconGrey,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: color.withValues(alpha: 0.18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Text(
                status.label,
                key: const Key('hermes_connection_status'),
                style: AppTheme.textBodyMedium.copyWith(
                  color: AppColors.textOnPrimary,
                ),
              ),
            ],
          ),
          if (errorMessage != null && errorMessage!.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              errorMessage!,
              key: const Key('hermes_connection_error'),
              style: AppTheme.textBodySmall.copyWith(
                color: AppColors.textOnPrimary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
