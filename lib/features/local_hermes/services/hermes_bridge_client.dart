import 'dart:async';
import 'dart:convert';

import 'package:logging/logging.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';
import 'package:noa/features/local_hermes/models/hermes_connection_status.dart';
import 'package:noa/features/local_hermes/services/hermes_socket.dart';
import 'package:noa/features/local_hermes/services/hermes_ws_url.dart';

final _log = Logger('HermesBridgeClient');

/// Incoming JSON from the Hermes bridge (object or A2UI array).
typedef HermesInboundHandler = void Function(Object? decoded);

/// Direct `wss://` client for `hermes-halo-bridge`.
///
/// Reconnects with backoff, sends periodic `ping`, and never logs the token.
class HermesBridgeClient {
  HermesBridgeClient({
    HermesSocketConnector? connector,
    this.pingInterval = LocalHermesConstants.pingInterval,
    this.reconnectMinDelay = LocalHermesConstants.reconnectMinDelay,
    this.reconnectMaxDelay = LocalHermesConstants.reconnectMaxDelay,
    this.connectTimeout = LocalHermesConstants.connectTimeout,
  }) : _connector = connector ?? connectHermesIoSocket;

  final HermesSocketConnector _connector;
  final Duration pingInterval;
  final Duration reconnectMinDelay;
  final Duration reconnectMaxDelay;
  final Duration connectTimeout;

  final _statusController =
      StreamController<HermesConnectionStatus>.broadcast();
  final _inboundController = StreamController<Object?>.broadcast();

  HermesSocket? _socket;
  StreamSubscription<dynamic>? _socketSub;
  Timer? _pingTimer;
  Timer? _reconnectTimer;

  String _wsUrl = LocalHermesConstants.defaultWsUrl;
  String _token = '';
  bool _wantConnected = false;
  bool _connecting = false;
  int _reconnectAttempt = 0;
  HermesConnectionStatus _status = HermesConnectionStatus.disconnected;

  Stream<HermesConnectionStatus> get statusStream => _statusController.stream;
  Stream<Object?> get inboundStream => _inboundController.stream;
  HermesConnectionStatus get status => _status;
  bool get isConnected => _status == HermesConnectionStatus.connected;

  /// Opens (or reopens) the socket with [wsUrl] and [token].
  Future<void> connect({required String wsUrl, required String token}) async {
    _wsUrl = wsUrl.trim().isEmpty
        ? LocalHermesConstants.defaultWsUrl
        : wsUrl.trim();
    _token = token;
    _wantConnected = true;
    _reconnectAttempt = 0;
    _reconnectTimer?.cancel();
    await _open();
  }

  /// Stops reconnects and closes the socket.
  Future<void> disconnect() async {
    _wantConnected = false;
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    await _closeSocket();
    _setStatus(HermesConnectionStatus.disconnected);
  }

  Future<void> dispose() async {
    await disconnect();
    await _statusController.close();
    await _inboundController.close();
  }

  void sendUserText(String text) {
    _send({'@type': 'user_text', 'text': text});
  }

  void requestHistory({int? beforeId}) {
    if (beforeId == null) {
      _send({'@type': 'history_request'});
      return;
    }
    _send({'@type': 'history_request', 'before_id': beforeId});
  }

  void sendPing() {
    _send({'@type': 'ping'});
  }

  void selectButton({required String surfaceId, required String label}) {
    _send({
      '@type': 'callAgentFunction',
      'surfaceId': surfaceId,
      'name': 'select',
      'arguments': {'label': label},
    });
  }

  void setHaloView(String view, {bool subscribe = true}) {
    _send({'@type': 'halo_view_set', 'view': view, 'subscribe': subscribe});
  }

  void requestSwarmStatus(String view) {
    _send({'@type': 'swarm_status_request', 'view': view});
  }

  void sendHaloNav(Map<String, Object?> payload) {
    _send(payload);
  }

  void sendAgentInput({
    required String project,
    required String role,
    required String text,
  }) {
    _send({
      '@type': 'agent_input',
      'project': project,
      'role': role,
      'text': text,
    });
  }

  Future<void> _open() async {
    if (!_wantConnected || _connecting) {
      return;
    }
    _connecting = true;
    _setStatus(
      _reconnectAttempt == 0
          ? HermesConnectionStatus.connecting
          : HermesConnectionStatus.reconnecting,
    );

    await _closeSocket();

    final uri = HermesWsUrl.connectUri(_wsUrl, token: _token);
    _log.info('Connecting Hermes bridge ${HermesWsUrl.describe(uri)}');

    try {
      final socket = await _connector(
        uri,
        headers: HermesWsUrl.headers(_token),
      ).timeout(connectTimeout);
      await socket.ready.timeout(connectTimeout);
      if (!_wantConnected) {
        await socket.close();
        return;
      }
      _socket = socket;
      _socketSub = socket.messages.listen(
        _onMessage,
        onError: _onSocketError,
        onDone: _onSocketDone,
        cancelOnError: true,
      );
      _reconnectAttempt = 0;
      _setStatus(HermesConnectionStatus.connected);
      _startPing();
    } catch (error, stack) {
      _log.warning(
        'Hermes bridge connect failed ${HermesWsUrl.describe(uri)}',
        error,
        stack,
      );
      await _closeSocket();
      if (!_wantConnected) {
        return;
      }
      if (HermesWsUrl.looksUnauthorized(error)) {
        _wantConnected = false;
        _setStatus(HermesConnectionStatus.authError);
        return;
      }
      _setStatus(HermesConnectionStatus.offline);
      _scheduleReconnect();
    } finally {
      _connecting = false;
    }
  }

  void _onMessage(dynamic data) {
    try {
      final decoded = data is String ? jsonDecode(data) : data;
      if (decoded is Map && decoded['@type'] == 'pong') {
        return;
      }
      if (!_inboundController.isClosed) {
        _inboundController.add(decoded);
      }
    } catch (error, stack) {
      _log.warning('Hermes bridge ignored a non-JSON frame', error, stack);
    }
  }

  void _onSocketError(Object error, StackTrace stack) {
    _log.warning('Hermes bridge socket error', error, stack);
    if (HermesWsUrl.looksUnauthorized(error)) {
      _wantConnected = false;
      _setStatus(HermesConnectionStatus.authError);
      unawaited(_closeSocket());
      return;
    }
    _handleDrop();
  }

  void _onSocketDone() {
    _log.info('Hermes bridge socket closed');
    _handleDrop();
  }

  void _handleDrop() {
    unawaited(_closeSocket());
    if (!_wantConnected) {
      _setStatus(HermesConnectionStatus.disconnected);
      return;
    }
    _setStatus(HermesConnectionStatus.reconnecting);
    _scheduleReconnect();
  }

  void _scheduleReconnect() {
    if (!_wantConnected) {
      return;
    }
    _reconnectTimer?.cancel();
    final shift = _reconnectAttempt.clamp(0, 5);
    final delayMs = reconnectMinDelay.inMilliseconds * (1 << shift);
    final capped = delayMs > reconnectMaxDelay.inMilliseconds
        ? reconnectMaxDelay.inMilliseconds
        : delayMs;
    _reconnectAttempt++;
    _log.info('Hermes bridge reconnect in ${capped}ms');
    _reconnectTimer = Timer(Duration(milliseconds: capped), () {
      unawaited(_open());
    });
  }

  void _startPing() {
    _pingTimer?.cancel();
    _pingTimer = Timer.periodic(pingInterval, (_) {
      if (_status == HermesConnectionStatus.connected) {
        sendPing();
      }
    });
  }

  void _send(Map<String, Object?> payload) {
    final socket = _socket;
    if (socket == null || _status != HermesConnectionStatus.connected) {
      _log.fine('Hermes bridge send skipped; socket not connected');
      return;
    }
    socket.send(jsonEncode(payload));
  }

  Future<void> _closeSocket() async {
    _pingTimer?.cancel();
    _pingTimer = null;
    await _socketSub?.cancel();
    _socketSub = null;
    final socket = _socket;
    _socket = null;
    if (socket != null) {
      try {
        await socket.close();
      } catch (_) {}
    }
  }

  void _setStatus(HermesConnectionStatus status) {
    if (_status == status) {
      return;
    }
    _status = status;
    if (!_statusController.isClosed) {
      _statusController.add(status);
    }
  }
}
