import 'dart:async';

import 'package:brilliant_ble/brilliant_bluetooth.dart';
import 'package:brilliant_ble/brilliant_device.dart';
import 'package:brilliant_ble/brilliant_scanned_device.dart';
import 'package:brilliant_msg/brilliant_msg.dart';
import 'package:logging/logging.dart';
import 'package:noa/controllers/device_controller.dart'
    show DeviceProtocolFlags, DeviceState;
import 'package:noa/controllers/display/tx_hud_chrome.dart';
import 'package:noa/controllers/display_controller.dart' show HaloLayout;
import 'package:noa/core/constants/bluetooth_constants.dart';
import 'package:noa/core/constants/device_constants.dart';
import 'package:noa/core/utils/halo_battery_status_parser.dart';
import 'package:noa/features/bluetooth/services/bluetooth_scanner.dart';
import 'package:noa/features/local_hermes/models/local_hermes_halo_state.dart';
import 'package:noa/features/local_hermes/services/hermes_halo_display.dart';
import 'package:noa/services/halo_device_bus.dart';
import 'package:noa/services/permission_service.dart';

final _log = Logger('LocalHermesHaloRelay');

/// BLE callbacks the Local Hermes Halo relay needs from Riverpod.
class LocalHermesHaloBindings {
  const LocalHermesHaloBindings({
    required this.setup,
    required this.deviceState,
    required this.bus,
    required this.existingDevice,
  });

  final Future<bool> Function(BrilliantDevice device) setup;
  final DeviceState Function() deviceState;
  final HaloDeviceBus bus;
  final BrilliantDevice? existingDevice;
}

/// Halo scan / connect / display relay for Local Hermes (no Brilliant Labs login).
class LocalHermesHaloRelay {
  LocalHermesHaloRelay({
    required this.bindings,
    BluetoothScanner? scanner,
    this.onState,
  }) : _scanner = scanner ?? BluetoothScanner();

  final LocalHermesHaloBindings Function() bindings;
  void Function(LocalHermesHaloState state)? onState;
  final BluetoothScanner _scanner;

  LocalHermesHaloState _state = const LocalHermesHaloState();
  StreamSubscription<BrilliantScannedDevice>? _scanSub;
  StreamSubscription<List<int>>? _dataSub;
  StreamSubscription<ClickType>? _clickSub;
  BrilliantDevice? _device;

  LocalHermesHaloState get state => _state;

  Future<void> startScan() async {
    _emit(
      _state.copyWith(
        phase: LocalHermesHaloPhase.searching,
        discovered: const [],
        clearError: true,
      ),
    );
    final allowed = await PermissionService().ensureBluetoothForScan();
    if (!allowed) {
      _emit(
        _state.copyWith(
          phase: LocalHermesHaloPhase.error,
          errorMessage: BluetoothConstants.bluetoothPermissionDeniedMessage,
        ),
      );
      return;
    }

    await _scanner.ensureScanStopped();
    final found = <BrilliantScannedDevice>[];
    _scanSub = _scanner.startScanning(autoStop: true).listen((device) {
      final id = device.device.remoteId;
      final index = found.indexWhere((d) => d.device.remoteId == id);
      if (index >= 0) {
        found[index] = device;
      } else {
        found.add(device);
      }
      _emit(_state.copyWith(discovered: List.of(found)));
    });
  }

  Future<void> stopScan() async {
    await _scanSub?.cancel();
    _scanSub = null;
    await _scanner.stopScanning();
    if (_state.phase == LocalHermesHaloPhase.searching) {
      _emit(_state.copyWith(phase: LocalHermesHaloPhase.disconnected));
    }
  }

  Future<void> connect(BrilliantScannedDevice scanned) async {
    await stopScan();
    _emit(
      _state.copyWith(
        phase: LocalHermesHaloPhase.connecting,
        deviceName: scanned.device.advName,
        clearError: true,
      ),
    );
    try {
      final device = await BrilliantBluetooth.connect(scanned)
          .timeout(BluetoothConstants.connectionTimeout);
      await _afterConnect(device);
    } catch (error, stack) {
      _log.warning('Halo connect failed', error, stack);
      _emit(
        _state.copyWith(
          phase: LocalHermesHaloPhase.error,
          errorMessage: error.toString().contains('Incomplete set of services')
              ? BluetoothConstants.incompleteServicesUserMessage
              : 'Could not connect to Halo. Put the glasses in pairing mode and try again.',
        ),
      );
    }
  }

  /// Reuse a Halo already bound by the full Noa app, if one is live.
  Future<void> attachExistingIfPresent() async {
    final existing = bindings().existingDevice;
    if (existing == null) {
      return;
    }
    await _afterConnect(existing);
  }

  Future<void> disconnect() async {
    await _clickSub?.cancel();
    _clickSub = null;
    await _dataSub?.cancel();
    _dataSub = null;
    final device = _device;
    _device = null;
    if (device != null) {
      try {
        await device.disconnect();
      } catch (error) {
        _log.fine('Halo disconnect: $error');
      }
    }
    _emit(const LocalHermesHaloState(phase: LocalHermesHaloPhase.disconnected));
  }

  Future<void> showThinking() async {
    if (!_state.isConnected) {
      return;
    }
    await _sendHud('thinking...');
  }

  Future<void> showReply(String text) async {
    if (!_state.isConnected) {
      return;
    }
    final pages = await HermesHaloDisplay.paginate(text);
    _emit(_state.copyWith(pages: pages, pageIndex: 0));
    await _showCurrentPage();
  }

  Future<void> nextPage() async {
    if (_state.pages.length <= 1) {
      return;
    }
    final next = (_state.pageIndex + 1) % _state.pages.length;
    _emit(_state.copyWith(pageIndex: next));
    await _showCurrentPage();
  }

  Future<void> previousPage() async {
    if (_state.pages.length <= 1) {
      return;
    }
    final prev =
        (_state.pageIndex - 1 + _state.pages.length) % _state.pages.length;
    _emit(_state.copyWith(pageIndex: prev));
    await _showCurrentPage();
  }

  Future<void> dispose() async {
    onState = null;
    await stopScan();
    await disconnect();
    await _scanner.dispose();
  }

  Future<void> _afterConnect(BrilliantDevice device) async {
    _device = device;
    final setupOk = await bindings().setup(device);
    if (!setupOk && bindings().deviceState().device == null) {
      throw StateError('Halo setup did not finish');
    }

    await _dataSub?.cancel();
    _dataSub = device.dataResponse.listen(_onData);
    await _clickSub?.cancel();
    _clickSub = RxClick(clickFlag: DeviceDataFlags.clickEvent)
        .attach(device.dataResponse)
        .listen((type) {
          if (type == ClickType.single) {
            unawaited(nextPage());
          }
        });

    _emit(
      _state.copyWith(
        phase: LocalHermesHaloPhase.connected,
        deviceName: device.device.advName.isNotEmpty
            ? device.device.advName
            : _state.deviceName,
        batteryPercent: bindings().deviceState().batteryPercent,
        isCharging: bindings().deviceState().isCharging,
        clearError: true,
      ),
    );
    await _sendHud('Hermes');
  }

  void _onData(List<int> data) {
    final battery = HaloBatteryStatusParser.parse(data);
    if (battery == null) {
      return;
    }
    _emit(
      _state.copyWith(
        batteryPercent: battery.percent,
        isCharging: battery.isCharging,
        clearBattery: battery.percent == null,
      ),
    );
  }

  Future<void> _showCurrentPage() async {
    final page = _state.currentPage;
    if (page == null) {
      return;
    }
    final suffix = page.hasMultiplePages
        ? '\n${page.index + 1}/${page.total}'
        : '';
    await _sendHud('${page.text}$suffix');
  }

  Future<void> _sendHud(String text) async {
    final device = _device ?? bindings().deviceState().device;
    if (device == null) {
      return;
    }
    final bus = bindings().bus;
    await bus.send(
      device,
      DeviceProtocolFlags.setLayoutFlag,
      TxCode(value: HaloLayout.textLayout.value).pack(),
    );
    await bus.send(
      device,
      DeviceProtocolFlags.lightStatusFlag,
      TxHudChrome.pack(capturingDot: false, text: text),
    );
  }

  void _emit(LocalHermesHaloState state) {
    _state = state;
    onState?.call(state);
  }
}
