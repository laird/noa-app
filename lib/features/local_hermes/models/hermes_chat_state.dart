import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';
import 'package:noa/features/local_hermes/models/hermes_chat_message.dart';
import 'package:noa/features/local_hermes/models/hermes_connection_status.dart';

class HermesChatState {
  const HermesChatState({
    this.messages = const [],
    this.status = HermesConnectionStatus.disconnected,
    this.isThinking = false,
    this.isLoadingHistory = false,
    this.isLoadingOlder = false,
    this.hasMoreHistory = true,
    this.wsUrl = LocalHermesConstants.defaultWsUrl,
    this.hasToken = false,
    this.errorMessage,
    this.healthMessage,
  });

  final List<HermesChatMessage> messages;
  final HermesConnectionStatus status;
  final bool isThinking;
  final bool isLoadingHistory;
  final bool isLoadingOlder;
  final bool hasMoreHistory;
  final String wsUrl;
  final bool hasToken;
  final String? errorMessage;
  final String? healthMessage;

  bool get canSend =>
      status == HermesConnectionStatus.connected && !isThinking && hasToken;

  HermesChatState copyWith({
    List<HermesChatMessage>? messages,
    HermesConnectionStatus? status,
    bool? isThinking,
    bool? isLoadingHistory,
    bool? isLoadingOlder,
    bool? hasMoreHistory,
    String? wsUrl,
    bool? hasToken,
    String? errorMessage,
    String? healthMessage,
    bool clearError = false,
    bool clearHealth = false,
  }) {
    return HermesChatState(
      messages: messages ?? this.messages,
      status: status ?? this.status,
      isThinking: isThinking ?? this.isThinking,
      isLoadingHistory: isLoadingHistory ?? this.isLoadingHistory,
      isLoadingOlder: isLoadingOlder ?? this.isLoadingOlder,
      hasMoreHistory: hasMoreHistory ?? this.hasMoreHistory,
      wsUrl: wsUrl ?? this.wsUrl,
      hasToken: hasToken ?? this.hasToken,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      healthMessage: clearHealth ? null : (healthMessage ?? this.healthMessage),
    );
  }
}
