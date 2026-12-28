import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:logging/logging.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';
import 'package:noa/features/local_hermes/models/hermes_chat_message.dart';
import 'package:noa/features/local_hermes/models/hermes_chat_state.dart';
import 'package:noa/features/local_hermes/models/hermes_connection_status.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_providers.dart';
import 'package:noa/features/local_hermes/services/hermes_a2ui_parser.dart';
import 'package:noa/features/local_hermes/services/hermes_bridge_client.dart';
import 'package:noa/features/local_hermes/services/hermes_history.dart';
import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';
import 'package:noa/features/local_hermes/providers/hermes_halo_view_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';
import 'package:noa/features/local_hermes/services/local_hermes_mode.dart';

final _log = Logger('HermesChatNotifier');

final hermesChatProvider =
    NotifierProvider<HermesChatNotifier, HermesChatState>(
      HermesChatNotifier.new,
    );

class HermesChatNotifier extends Notifier<HermesChatState> {
  StreamSubscription<HermesConnectionStatus>? _statusSub;
  StreamSubscription<Object?>? _inboundSub;
  int _localId = -1;
  bool _awaitingOlder = false;
  bool _started = false;

  HermesBridgeClient get _client => ref.read(hermesBridgeClientProvider);

  @override
  HermesChatState build() {
    ref.onDispose(() {
      unawaited(_statusSub?.cancel());
      unawaited(_inboundSub?.cancel());
    });
    return HermesChatState(wsUrl: LocalHermesMode.defaultWsUrl());
  }

  Future<void> start() async {
    if (_started) {
      return;
    }
    _started = true;
    _statusSub = _client.statusStream.listen(_onStatus);
    _inboundSub = _client.inboundStream.listen(_onInbound);
    await reloadSettingsAndConnect();
  }

  Future<void> reloadSettingsAndConnect() async {
    final store = ref.read(hermesSettingsStoreProvider);
    var url = await store.readWsUrl();
    if (url.trim().isEmpty) {
      url = LocalHermesMode.defaultWsUrl();
    }
    var token = await store.readToken();
    token ??= LocalHermesMode.dartDefineBridgeToken();
    if (token != null && token.isNotEmpty) {
      final saved = await store.readToken();
      if (saved == null || saved.isEmpty) {
        await store.saveToken(token);
      }
    }

    state = state.copyWith(
      wsUrl: url,
      hasToken: token != null && token.isNotEmpty,
      clearError: true,
    );

    if (token == null || token.isEmpty) {
      state = state.copyWith(
        status: HermesConnectionStatus.authError,
        errorMessage: 'Add the Hermes bridge token in settings to connect.',
      );
      return;
    }

    await _client.connect(wsUrl: url, token: token);
  }

  Future<void> sendText(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || !state.canSend) {
      return;
    }
    final local = HermesChatMessage(
      id: _localId--,
      role: HermesChatRole.user,
      content: trimmed,
      timestamp: DateTime.now().toUtc(),
      isLocal: true,
    );
    state = state.copyWith(
      messages: [...state.messages, local],
      isThinking: true,
      clearError: true,
    );
    final view = ref.read(hermesHaloViewProvider);
    if (view.isAgentChat) {
      final sessions = view.cursor.sessions;
      final role = sessions.isEmpty
          ? (view.cursor.worker <= 0
                ? 'manager'
                : 'worker-${view.cursor.worker}')
          : sessions[view.cursor.worker.clamp(0, sessions.length - 1)].role;
      _client.sendAgentInput(project: view.slot!, role: role, text: trimmed);
      state = state.copyWith(isThinking: false);
      return;
    }
    _client.sendUserText(trimmed);
    ref.read(hermesHaloViewProvider.notifier).jumpToHermesHud();
    unawaited(ref.read(localHermesHaloProvider.notifier).showThinking());
  }

  Future<void> selectButton(HermesChatButton button) async {
    if (!state.canSend) {
      return;
    }
    state = state.copyWith(isThinking: true, clearError: true);
    _client.selectButton(surfaceId: button.surfaceId, label: button.label);
  }

  Future<void> loadOlder() async {
    if (state.isLoadingOlder || !state.hasMoreHistory) {
      return;
    }
    if (state.status != HermesConnectionStatus.connected) {
      return;
    }
    final beforeId = oldestHermesHistoryId(state.messages);
    if (beforeId == null) {
      state = state.copyWith(hasMoreHistory: false);
      return;
    }
    _awaitingOlder = true;
    state = state.copyWith(isLoadingOlder: true);
    _client.requestHistory(beforeId: beforeId);
  }

  Future<void> saveSettings({required String wsUrl, String? token}) async {
    final store = ref.read(hermesSettingsStoreProvider);
    await store.saveWsUrl(wsUrl);
    if (token != null && token.trim().isNotEmpty) {
      await store.saveToken(token.trim());
    }
    await _client.disconnect();
    _started = true;
    await reloadSettingsAndConnect();
  }

  Future<void> testConnection({String? wsUrl}) async {
    final url = (wsUrl ?? state.wsUrl).trim();
    state = state.copyWith(healthMessage: 'Testing connection...');
    final result = await ref.read(hermesHealthCheckerProvider)(url);
    state = state.copyWith(healthMessage: result.message);
  }

  void _onStatus(HermesConnectionStatus status) {
    state = state.copyWith(
      status: status,
      errorMessage: status == HermesConnectionStatus.authError
          ? LocalHermesConstants.authErrorMessage
          : state.errorMessage,
      clearError: status == HermesConnectionStatus.connected,
    );
    if (status == HermesConnectionStatus.connected) {
      state = state.copyWith(isLoadingHistory: true);
      _client.requestHistory();
      ref.read(hermesHaloViewProvider.notifier).onBridgeConnected();
    }
    if (status != HermesConnectionStatus.connected &&
        status != HermesConnectionStatus.connecting &&
        status != HermesConnectionStatus.reconnecting) {
      state = state.copyWith(isThinking: false);
    }
  }

  void _onInbound(Object? decoded) {
    if (decoded is List) {
      _onReply(decoded);
      return;
    }
    if (decoded is! Map) {
      return;
    }
    final map = Map<String, dynamic>.from(decoded);
    final type = map['@type'] as String?;
    if (type == 'history') {
      _onHistory(map);
      return;
    }
    if (type == 'pong') {
      return;
    }
    if (type == 'halo_image') {
      final image = parseHaloImageMessage(map);
      if (image != null) {
        ref.read(hermesHaloViewProvider.notifier).onHaloImage(image);
      }
      return;
    }
    if (type == 'halo_view') {
      final view = parseHaloViewMessage(map);
      if (view != null) {
        ref.read(hermesHaloViewProvider.notifier).onHaloView(view);
      }
      return;
    }
    if (type == 'agent_input_result') {
      ref
          .read(hermesHaloViewProvider.notifier)
          .onAgentInputResult(
            ok: map['ok'] == true,
            project: map['project'] as String? ?? '',
            role: map['role'] as String? ?? '',
            detail: map['detail'] as String? ?? '',
          );
      return;
    }
    // A single A2UI object is unexpected but parseable.
    if (type == 'updateComponents' || type == 'createSurface') {
      _onReply([map]);
    }
  }

  void _onHistory(Map<String, dynamic> map) {
    final page = parseHermesHistoryMessages(map);
    if (_awaitingOlder) {
      _awaitingOlder = false;
      final merged = prependOlderHermesHistory(
        currentChronological: state.messages,
        olderNewestFirst: page,
      );
      state = state.copyWith(
        messages: merged,
        isLoadingOlder: false,
        hasMoreHistory: page.length >= LocalHermesConstants.historyPageSize,
      );
      return;
    }

    final merged = mergeLatestHermesHistory(
      current: state.messages,
      latestNewestFirst: page,
    );
    state = state.copyWith(
      messages: merged,
      isLoadingHistory: false,
      hasMoreHistory:
          page.length >= LocalHermesConstants.historyPageSize ||
          state.messages.length > page.length,
    );
  }

  void _onReply(Object? decoded) {
    final reply = parseHermesA2uiReply(decoded);
    if (reply == null) {
      _log.warning('Hermes reply could not be parsed');
      state = state.copyWith(
        isThinking: false,
        errorMessage: 'Hermes sent a reply that could not be read.',
      );
      return;
    }
    final message = HermesChatMessage(
      id: _localId--,
      role: HermesChatRole.assistant,
      content: reply.text,
      timestamp: DateTime.now().toUtc(),
      buttons: reply.buttons,
      surfaceId: reply.surfaceId,
      isLocal: true,
    );
    state = state.copyWith(
      messages: [...state.messages, message],
      isThinking: false,
      clearError: true,
    );
    ref.read(hermesHaloViewProvider.notifier).jumpToHermesHud();
    unawaited(ref.read(localHermesHaloProvider.notifier).showReply(reply.text));
  }
}
