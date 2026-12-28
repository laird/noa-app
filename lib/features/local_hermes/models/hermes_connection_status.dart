/// Visible Local Hermes socket state.
enum HermesConnectionStatus {
  disconnected,
  connecting,
  connected,
  reconnecting,
  authError,
  offline,
}

extension HermesConnectionStatusLabel on HermesConnectionStatus {
  String get label {
    switch (this) {
      case HermesConnectionStatus.disconnected:
        return 'Offline';
      case HermesConnectionStatus.connecting:
        return 'Connecting';
      case HermesConnectionStatus.connected:
        return 'Connected';
      case HermesConnectionStatus.reconnecting:
        return 'Reconnecting';
      case HermesConnectionStatus.authError:
        return 'Auth error';
      case HermesConnectionStatus.offline:
        return 'Offline';
    }
  }
}
