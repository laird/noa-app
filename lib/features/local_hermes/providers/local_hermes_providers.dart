import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/features/local_hermes/services/hermes_bridge_client.dart';
import 'package:noa/features/local_hermes/services/hermes_health_check.dart';
import 'package:noa/features/local_hermes/services/hermes_settings_store.dart';
import 'package:noa/features/local_hermes/services/local_hermes_mode.dart';

final hermesSettingsStoreProvider = Provider<HermesSettingsStore>(
  (ref) => PersistentHermesSettingsStore(),
);

final hermesBridgeClientProvider = Provider<HermesBridgeClient>((ref) {
  final client = HermesBridgeClient();
  ref.onDispose(client.dispose);
  return client;
});

final hermesHealthCheckerProvider = Provider<HermesHealthChecker>(
  (ref) => checkHermesHealth,
);

typedef HermesHealthChecker = Future<HermesHealthResult> Function(String wsUrl);

/// Whether Local Hermes is the active UI. Starts from launch config / saved flag.
final localHermesEnabledProvider =
    NotifierProvider<LocalHermesEnabledNotifier, bool>(
      LocalHermesEnabledNotifier.new,
    );

class LocalHermesEnabledNotifier extends Notifier<bool> {
  @override
  bool build() => LocalHermesMode.isEnabledAtStartup();

  Future<void> setEnabled(bool enabled) async {
    await ref.read(hermesSettingsStoreProvider).saveEnabled(enabled);
    state = enabled;
  }
}

/// True when this process started in Local Hermes and never booted Firebase.
final localHermesStandaloneLaunchProvider = Provider<bool>((ref) => false);
