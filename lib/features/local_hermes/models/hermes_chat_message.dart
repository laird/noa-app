/// One turn in the Local Hermes thread.
class HermesChatMessage {
  const HermesChatMessage({
    required this.id,
    required this.role,
    required this.content,
    this.timestamp,
    this.buttons = const [],
    this.surfaceId,
    this.isLocal = false,
  });

  /// Bridge history id. Local (not-yet-acked) turns use a negative id.
  final int id;
  final HermesChatRole role;
  final String content;
  final DateTime? timestamp;
  final List<HermesChatButton> buttons;
  final String? surfaceId;

  /// True when this turn was added on the phone before history caught up.
  final bool isLocal;

  bool get isUser => role == HermesChatRole.user;
  bool get isAssistant => role == HermesChatRole.assistant;

  HermesChatMessage copyWith({
    int? id,
    HermesChatRole? role,
    String? content,
    DateTime? timestamp,
    List<HermesChatButton>? buttons,
    String? surfaceId,
    bool? isLocal,
  }) {
    return HermesChatMessage(
      id: id ?? this.id,
      role: role ?? this.role,
      content: content ?? this.content,
      timestamp: timestamp ?? this.timestamp,
      buttons: buttons ?? this.buttons,
      surfaceId: surfaceId ?? this.surfaceId,
      isLocal: isLocal ?? this.isLocal,
    );
  }
}

enum HermesChatRole { user, assistant }

/// Optional A2UI button on an assistant surface.
class HermesChatButton {
  const HermesChatButton({required this.label, required this.surfaceId});

  final String label;
  final String surfaceId;
}
