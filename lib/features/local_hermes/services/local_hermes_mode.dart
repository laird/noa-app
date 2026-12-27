import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:noa/core/storage/app_storage.dart';
import 'package:noa/core/storage/storage_keys.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';

/// Resolves whether Local Hermes is the launch mode, and the default URL / token.
///
/// Token sources, in order: saved secure storage, `--dart-define`. Never `.env`
/// (that file is bundled into the app).
abstract final class LocalHermesMode {
  LocalHermesMode._();

  static const dartDefineEnabled = String.fromEnvironment('LOCAL_HERMES');
  static const dartDefineWsUrl = String.fromEnvironment('HERMES_WS_URL');
  static const dartDefineToken = String.fromEnvironment('HERMES_BRIDGE_TOKEN');

  /// True when this process should skip Brilliant Labs login and open chat.
  static bool isEnabledAtStartup() {
    if (AppStorage.isReady) {
      final saved = AppStorage.instance.getBool(StorageKeys.localHermesEnabled);
      if (saved != null) {
        return saved;
      }
    }
    return _truthy(dartDefineEnabled) || _truthy(_env('LOCAL_HERMES'));
  }

  static String defaultWsUrl() {
    if (dartDefineWsUrl.trim().isNotEmpty) {
      return dartDefineWsUrl.trim();
    }
    final envUrl = _env('HERMES_WS_URL');
    if (envUrl != null && envUrl.trim().isNotEmpty) {
      return envUrl.trim();
    }
    return LocalHermesConstants.defaultWsUrl;
  }

  /// Optional pre-fill from `--dart-define=HERMES_BRIDGE_TOKEN=...`.
  static String? dartDefineBridgeToken() {
    final token = dartDefineToken.trim();
    if (token.isEmpty) {
      return null;
    }
    return token;
  }

  static bool _truthy(String? value) {
    if (value == null) {
      return false;
    }
    switch (value.trim().toLowerCase()) {
      case '1':
      case 'true':
      case 'yes':
      case 'on':
        return true;
      default:
        return false;
    }
  }

  static String? _env(String key) {
    try {
      return dotenv.env[key];
    } catch (_) {
      return null;
    }
  }
}
