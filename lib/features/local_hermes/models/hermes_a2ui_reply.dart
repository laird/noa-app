import 'package:noa/features/local_hermes/models/hermes_chat_message.dart';

/// Parsed Hermes reply extracted from an A2UI 1.0 surface batch.
class HermesA2uiReply {
  const HermesA2uiReply({
    required this.text,
    required this.surfaceId,
    this.buttons = const [],
  });

  final String text;
  final String surfaceId;
  final List<HermesChatButton> buttons;
}
