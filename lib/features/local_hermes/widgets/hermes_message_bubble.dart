import 'package:material_ui/material_ui.dart';
import 'package:noa/core/theme/app_colors.dart';
import 'package:noa/core/theme/app_theme.dart';
import 'package:noa/core/theme/chat_bubble_theme.dart';
import 'package:noa/features/local_hermes/models/hermes_chat_message.dart';

class HermesMessageBubble extends StatelessWidget {
  const HermesMessageBubble({
    super.key,
    required this.message,
    this.onButtonTap,
  });

  final HermesChatMessage message;
  final ValueChanged<HermesChatButton>? onButtonTap;

  @override
  Widget build(BuildContext context) {
    final theme = ChatBubbleTheme.forContext(context);
    final isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.sizeOf(context).width * 0.82,
        ),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isUser ? theme.userBackground : theme.aiBackground,
            borderRadius: BorderRadius.circular(16),
            border: isUser
                ? null
                : Border.all(color: theme.border.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.content,
                style: AppTheme.textBodyLarge.copyWith(
                  color: isUser ? theme.userText : theme.aiText,
                ),
              ),
              if (message.buttons.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final button in message.buttons)
                      OutlinedButton(
                        onPressed: onButtonTap == null
                            ? null
                            : () => onButtonTap!(button),
                        child: Text(
                          button.label,
                          style: AppTheme.textBodyMedium.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
