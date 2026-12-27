import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:noa/core/storage/app_storage.dart';
import 'package:noa/core/storage/storage_keys.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';

/// Saved Local Hermes URL, token, and mode flag.
abstract class HermesSettingsStore {
  Future<String> readWsUrl();
  Future<void> saveWsUrl(String url);
  Future<String?> readToken();
  Future<void> saveToken(String token);
  Future<void> clearToken();
  bool? readEnabledOverride();
  Future<void> saveEnabled(bool enabled);
}

/// MMKV for the URL and mode; Keychain / Keystore for the bridge token.
class PersistentHermesSettingsStore implements HermesSettingsStore {
  PersistentHermesSettingsStore({FlutterSecureStorage? secureStorage})
    : _secure =
          secureStorage ??
          const FlutterSecureStorage(
            aOptions: AndroidOptions(migrateOnAlgorithmChange: true),
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const _tokenKey = 'hermes_bridge_token';

  final FlutterSecureStorage _secure;

  @override
  Future<String> readWsUrl() async {
    if (!AppStorage.isReady) {
      return LocalHermesConstants.defaultWsUrl;
    }
    final saved = AppStorage.instance.getString(StorageKeys.localHermesWsUrl);
    if (saved == null || saved.trim().isEmpty) {
      return LocalHermesConstants.defaultWsUrl;
    }
    return saved.trim();
  }

  @override
  Future<void> saveWsUrl(String url) async {
    if (!AppStorage.isReady) {
      return;
    }
    await AppStorage.instance.setString(
      StorageKeys.localHermesWsUrl,
      url.trim(),
    );
  }

  @override
  Future<String?> readToken() {
    return _secure.read(key: _tokenKey);
  }

  @override
  Future<void> saveToken(String token) {
    return _secure.write(key: _tokenKey, value: token);
  }

  @override
  Future<void> clearToken() {
    return _secure.delete(key: _tokenKey);
  }

  @override
  bool? readEnabledOverride() {
    if (!AppStorage.isReady) {
      return null;
    }
    return AppStorage.instance.getBool(StorageKeys.localHermesEnabled);
  }

  @override
  Future<void> saveEnabled(bool enabled) async {
    if (!AppStorage.isReady) {
      return;
    }
    await AppStorage.instance.setBool(StorageKeys.localHermesEnabled, enabled);
  }
}

/// In-memory store for tests.
class MemoryHermesSettingsStore implements HermesSettingsStore {
  MemoryHermesSettingsStore({
    this.wsUrl = LocalHermesConstants.defaultWsUrl,
    this.token,
    this.enabled,
  });

  String wsUrl;
  String? token;
  bool? enabled;

  @override
  Future<String> readWsUrl() async => wsUrl;

  @override
  Future<void> saveWsUrl(String url) async {
    wsUrl = url;
  }

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> saveToken(String value) async {
    token = value;
  }

  @override
  Future<void> clearToken() async {
    token = null;
  }

  @override
  bool? readEnabledOverride() => enabled;

  @override
  Future<void> saveEnabled(bool value) async {
    enabled = value;
  }
}
