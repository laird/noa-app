import 'dart:async';

import 'package:brilliant_msg/rx/click.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';
import 'package:noa/features/local_hermes/models/halo_spatial.dart';
import 'package:noa/features/local_hermes/models/hermes_halo_view_state.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_providers.dart';
import 'package:noa/features/local_hermes/services/halo_button_mapping.dart';

final hermesHaloViewProvider =
    NotifierProvider<HermesHaloViewNotifier, HermesHaloViewState>(
      HermesHaloViewNotifier.new,
    );

class HermesHaloViewNotifier extends Notifier<HermesHaloViewState> {
  @override
  HermesHaloViewState build() => const HermesHaloViewState();

  void onBridgeConnected() {
    ref.read(localHermesHaloProvider.notifier).clickHandler = handleHaloClick;
    state = const HermesHaloViewState();
    _sendNav();
  }

  void handleHaloClick(ClickType type) {
    final action = mapHaloButton(
      type: type,
      level: state.level,
      slot: state.slot,
    );
    switch (action) {
      case HaloButtonAction.moveRight:
        moveRight();
      case HaloButtonAction.lookUp:
        lookUpLevel();
      case HaloButtonAction.lookDown:
        lookDownLevel();
      case HaloButtonAction.togglePin:
        togglePinned();
      case HaloButtonAction.refresh:
        _sendNav();
    }
  }

  void setForeground(bool foreground) {
    state = state.copyWith(foreground: foreground);
    if (foreground) {
      _sendNav();
    }
  }

  void lookUpLevel() {
    _apply(lookUp(state.cursor));
  }

  void lookDownLevel() {
    _apply(lookDown(state.cursor));
  }

  void moveLeft() {
    _moveHorizontal(right: false);
  }

  void moveRight() {
    _moveHorizontal(right: true);
  }

  void togglePinned() {
    _apply(togglePin(state.cursor));
  }

  void jumpToHermesHud() {
    _apply(cursorOnHermesHud(state.cursor));
  }

  void onHaloImage(HaloImageMessage message) {
    final localSlotUnset = state.cursor.slotUnset;
    final incomingLevel = message.spatial.level;
    if (localSlotUnset && incomingLevel != 1 && state.level != incomingLevel) {
      // Still adopt spatial so the first rendered frame wins.
    }
    final adopted = adoptSpatial(state.cursor, message.spatial);
    final slots = message.slots.isNotEmpty ? message.slots : adopted.slots;
    state = state.copyWith(
      cursor: adopted.copyWith(slots: slots),
      summary: message.summary,
      hermes: message.hermes,
      pngBytes: message.hermesHud ? null : message.pngBytes,
      caption: message.caption,
      breadcrumb: message.spatial.breadcrumb.isNotEmpty
          ? message.spatial.breadcrumb
          : (message.caption ?? state.breadcrumb),
      hermesHud: message.hermesHud,
      pages: message.spatial.pages ?? state.pages,
      clearImage: message.hermesHud,
    );

    final halo = ref.read(localHermesHaloProvider.notifier);
    if (message.hermesHud) {
      unawaited(halo.showHermesText());
      return;
    }
    if (message.pngBytes.isNotEmpty) {
      unawaited(halo.showHaloImage(message.pngBytes));
    }
  }

  void onHaloView(HaloViewMessage message) {
    state = state.copyWith(summary: message.summary, hermes: message.hermes);
  }

  void onAgentInputResult({
    required bool ok,
    required String project,
    required String role,
    required String detail,
  }) {
    final prefix = ok ? 'Sent' : 'Failed';
    state = state.copyWith(
      agentStatus:
          '$prefix $project / $role${detail.isEmpty ? '' : ': $detail'}',
    );
  }

  void _moveHorizontal({required bool right}) {
    if (state.cursor.isHermesHud) {
      final halo = ref.read(localHermesHaloProvider.notifier);
      unawaited(right ? halo.nextPage() : halo.previousPage());
      return;
    }
    _apply(moveHorizontal(state.cursor, right: right));
  }

  void _apply(HaloNavCursor next) {
    if (next.level == state.cursor.level &&
        next.slot == state.cursor.slot &&
        next.worker == state.cursor.worker &&
        next.pinned == state.cursor.pinned &&
        next.page == state.cursor.page) {
      return;
    }
    state = state.copyWith(cursor: next);
    _sendNav();
  }

  void _sendNav() {
    final client = ref.read(hermesBridgeClientProvider);
    if (!client.isConnected) {
      return;
    }
    client.sendHaloNav(haloNavPayload(state.cursor));
  }
}
