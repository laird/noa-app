import 'package:brilliant_ble/brilliant_scanned_device.dart';
import 'package:noa/features/local_hermes/services/hermes_halo_display.dart';

enum LocalHermesHaloPhase {
  disconnected,
  searching,
  connecting,
  connected,
  error,
}

class LocalHermesHaloState {
  const LocalHermesHaloState({
    this.phase = LocalHermesHaloPhase.disconnected,
    this.deviceName = '',
    this.batteryPercent,
    this.isCharging = false,
    this.errorMessage,
    this.discovered = const [],
    this.pages = const [],
    this.pageIndex = 0,
  });

  final LocalHermesHaloPhase phase;
  final String deviceName;
  final int? batteryPercent;
  final bool isCharging;
  final String? errorMessage;
  final List<BrilliantScannedDevice> discovered;
  final List<HermesHaloPage> pages;
  final int pageIndex;

  bool get isConnected => phase == LocalHermesHaloPhase.connected;

  String get compactLabel {
    switch (phase) {
      case LocalHermesHaloPhase.disconnected:
        return 'Halo';
      case LocalHermesHaloPhase.searching:
        return 'Searching';
      case LocalHermesHaloPhase.connecting:
        return 'Connecting';
      case LocalHermesHaloPhase.connected:
        final battery = batteryPercent;
        if (battery != null) {
          return 'Halo $battery%';
        }
        return 'Connected';
      case LocalHermesHaloPhase.error:
        return 'Halo error';
    }
  }

  HermesHaloPage? get currentPage {
    if (pages.isEmpty || pageIndex < 0 || pageIndex >= pages.length) {
      return null;
    }
    return pages[pageIndex];
  }

  LocalHermesHaloState copyWith({
    LocalHermesHaloPhase? phase,
    String? deviceName,
    int? batteryPercent,
    bool? isCharging,
    String? errorMessage,
    List<BrilliantScannedDevice>? discovered,
    List<HermesHaloPage>? pages,
    int? pageIndex,
    bool clearError = false,
    bool clearBattery = false,
  }) {
    return LocalHermesHaloState(
      phase: phase ?? this.phase,
      deviceName: deviceName ?? this.deviceName,
      batteryPercent: clearBattery
          ? null
          : (batteryPercent ?? this.batteryPercent),
      isCharging: isCharging ?? this.isCharging,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      discovered: discovered ?? this.discovered,
      pages: pages ?? this.pages,
      pageIndex: pageIndex ?? this.pageIndex,
    );
  }
}
