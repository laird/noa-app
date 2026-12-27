import 'dart:async';

import 'package:brilliant_msg/rx/click.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';
import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';
import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';
import 'package:noa/features/local_hermes/models/hermes_halo_view_state.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_halo_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_providers.dart';
import 'package:noa/features/local_hermes/services/halo_button_mapping.dart';

final hermesHaloViewProvider =
    NotifierProvider<HermesHaloViewNotifier, HermesHaloViewState>(
      HermesHaloViewNotifier.new,
    );

class HermesHaloViewNotifier extends Notifier<HermesHaloViewState> {
  Timer? _refreshTimer;

  @override
  HermesHaloViewState build() {
    ref.onDispose(() {
      _refreshTimer?.cancel();
    });
    return const HermesHaloViewState();
  }

  void onBridgeConnected() {
    ref.read(localHermesHaloProvider.notifier).clickHandler = handleHaloClick;
    setView(HaloAmbientView.swarm);
  }

  void handleHaloClick(ClickType type) {
    final halo = ref.read(localHermesHaloProvider.notifier);
    final action = mapHaloButton(
      type: type,
      view: state.view,
      hasMoreTextPages: halo.hasMoreTextPages,
    );
    switch (action) {
      case HaloButtonAction.nextTextPage:
        unawaited(halo.nextPage());
      case HaloButtonAction.cycleView:
        cycleView();
      case HaloButtonAction.toggleHermes:
        toggleHermes();
      case HaloButtonAction.refreshGraphic:
        refreshGraphic();
    }
  }

  void setForeground(bool foreground) {
    state = state.copyWith(foreground: foreground);
    _syncRefreshTimer();
    if (foreground && state.view.showsGraphic) {
      refreshGraphic();
    }
  }

  void setView(HaloAmbientView view) {
    state = state.copyWith(view: view);
    final client = ref.read(hermesBridgeClientProvider);
    if (client.isConnected) {
      client.setHaloView(view.wireName);
      if (view.showsGraphic) {
        client.requestSwarmStatus(view.wireName);
      }
    }
    _syncRefreshTimer();
    unawaited(_syncHaloDisplay());
  }

  void cycleView() {
    setView(state.view.next);
  }

  void toggleHermes() {
    setView(
      state.view == HaloAmbientView.hermes
          ? HaloAmbientView.swarm
          : HaloAmbientView.hermes,
    );
  }

  void refreshGraphic() {
    if (!state.view.showsGraphic) {
      return;
    }
    final client = ref.read(hermesBridgeClientProvider);
    if (client.isConnected) {
      client.requestSwarmStatus(state.view.wireName);
    }
  }

  void onHaloImage(HaloImageMessage message) {
    state = state.copyWith(
      summary: message.summary,
      hermes: message.hermes,
      pngBytes: message.view == state.view ? message.pngBytes : state.pngBytes,
      caption: message.view == state.view ? message.caption : state.caption,
    );
    if (message.view == state.view && state.view.showsGraphic) {
      unawaited(
        ref
            .read(localHermesHaloProvider.notifier)
            .showHaloImage(message.pngBytes),
      );
    }
  }

  void onHaloView(HaloViewMessage message) {
    state = state.copyWith(
      view: message.view,
      summary: message.summary,
      hermes: message.hermes,
    );
    _syncRefreshTimer();
    unawaited(_syncHaloDisplay());
  }

  Future<void> _syncHaloDisplay() async {
    final halo = ref.read(localHermesHaloProvider.notifier);
    if (state.view.showsGraphic) {
      final bytes = state.pngBytes;
      if (bytes != null) {
        await halo.showHaloImage(bytes);
      }
      return;
    }
    await halo.showHermesText();
  }

  void _syncRefreshTimer() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
    if (!state.foreground || !state.view.showsGraphic) {
      return;
    }
    _refreshTimer = Timer.periodic(
      LocalHermesConstants.swarmRefreshInterval,
      (_) => refreshGraphic(),
    );
  }
}
