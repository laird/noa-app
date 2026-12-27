import 'package:material_ui/material_ui.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';
import 'package:noa/widgets/thinking_dots.dart';

class HermesThinkingIndicator extends StatelessWidget {
  const HermesThinkingIndicator({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ThinkingDots(
            variant: ThinkingDotsVariant.light,
            contentAlignment: Alignment.centerLeft,
          ),
          const SizedBox(height: 6),
          Text(
            LocalHermesConstants.thinkingLabel,
            key: const Key('hermes_thinking_label'),
            style: AppTheme.textBodySmall.copyWith(
              color: AppColors.textOnPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
