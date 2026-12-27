/// Public Local Hermes defaults. Secrets never live here.
abstract final class LocalHermesConstants {
  LocalHermesConstants._();

  /// Tailscale MagicDNS WebSocket URL for the Hermes bridge on nuc-1.
  static const String defaultWsUrl = 'wss://nuc-1.tail04f2b7.ts.net/ws';

  /// Health endpoint path on the same host as the WebSocket.
  static const String healthzPath = '/healthz';

  /// Latest history page size from the bridge.
  static const int historyPageSize = 10;

  /// Keepalive interval. Replies can take minutes; ping keeps the socket up.
  static const Duration pingInterval = Duration(seconds: 25);

  /// First reconnect delay; doubles up to [reconnectMaxDelay].
  static const Duration reconnectMinDelay = Duration(seconds: 1);

  static const Duration reconnectMaxDelay = Duration(seconds: 30);

  /// Handshake / health HTTP timeout. Chat turns themselves are not timed out.
  static const Duration connectTimeout = Duration(seconds: 20);

  static const Duration healthTimeout = Duration(seconds: 10);

  /// Shown when the bridge reports that Hermes failed.
  static const String hermesUnavailableText =
      '(Hermes is unavailable right now)';

  static const String thinkingLabel = 'thinking / running tools...';

  static const String authErrorMessage =
      'Bridge auth failed. Check the token in Local Hermes settings.';

  /// Foreground refresh for swarm / managers graphics.
  static const Duration swarmRefreshInterval = Duration(seconds: 15);
}
