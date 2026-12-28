import 'dart:async';
import 'dart:typed_data';

import 'package:brilliant_ble/brilliant_scanned_device.dart';
import 'package:brilliant_msg/rx/click.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/controllers/device_controller.dart';
import 'package:noa/features/local_hermes/models/local_hermes_halo_state.dart';
import 'package:noa/features/local_hermes/services/local_hermes_halo_relay.dart';
import 'package:noa/services/halo_device_bus.dart';

final localHermesHaloProvider =
    NotifierProvider<LocalHermesHaloNotifier, LocalHermesHaloState>(
      LocalHermesHaloNotifier.new,
    );

/// True while Local Hermes owns Halo button clicks for reply paging.
final localHermesHaloPagingActiveProvider = Provider<bool>((ref) {
  return ref.watch(localHermesHaloProvider.select((s) => s.isConnected));
});

class LocalHermesHaloNotifier extends Notifier<LocalHermesHaloState> {
  LocalHermesHaloRelay? _relay;
  void Function(ClickType type)? clickHandler;

  @override
  LocalHermesHaloState build() {
    ref.onDispose(() {
      unawaited(_relay?.dispose());
    });
    return const LocalHermesHaloState();
  }

  LocalHermesHaloRelay get _ensureRelay {
    return _relay ??= LocalHermesHaloRelay(
      bindings: () {
        final device = ref.read(deviceControllerProvider.notifier);
        return LocalHermesHaloBindings(
          setup: device.performPostConnectionSetup,
          deviceState: () => ref.read(deviceControllerProvider),
          bus: ref.read(haloDeviceBusProvider.notifier),
          existingDevice: ref.read(deviceControllerProvider).device,
        );
      },
      onState: (next) {
        if (ref.mounted) {
          state = next;
        }
      },
      onClick: _onHaloClick,
    );
  }

  void _onHaloClick(ClickType type) {
    if (!ref.mounted) {
      return;
    }
    clickHandler?.call(type);
  }

  Future<void> startScan() => _ensureRelay.startScan();

  Future<void> stopScan() => _ensureRelay.stopScan();

  Future<void> connect(BrilliantScannedDevice device) =>
      _ensureRelay.connect(device);

  Future<void> attachExistingIfPresent() =>
      _ensureRelay.attachExistingIfPresent();

  Future<void> disconnect() => _ensureRelay.disconnect();

  Future<void> showThinking() => _ensureRelay.showThinking();

  Future<void> showReply(String text) => _ensureRelay.showReply(text);

  Future<void> showHaloImage(Uint8List pngBytes) =>
      _ensureRelay.showHaloImage(pngBytes);

  Future<void> showHermesText() => _ensureRelay.showHermesText();

  bool get hasMoreTextPages => state.pages.length > 1;

  Future<void> nextPage() => _ensureRelay.nextPage();

  Future<void> previousPage() => _ensureRelay.previousPage();
}
