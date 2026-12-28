import 'dart:typed_data';

import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';
import 'package:noa/features/local_hermes/models/halo_spatial.dart';

class HermesHaloViewState {
  const HermesHaloViewState({
    this.cursor = const HaloNavCursor(),
    this.pngBytes,
    this.caption,
    this.breadcrumb = '',
    this.summary = const HaloSwarmSummary(),
    this.hermes = const HaloHermesStatus(),
    this.hermesHud = false,
    this.pages = 0,
    this.foreground = true,
    this.agentStatus,
  });

  final HaloNavCursor cursor;
  final Uint8List? pngBytes;
  final String? caption;
  final String breadcrumb;
  final HaloSwarmSummary summary;
  final HaloHermesStatus hermes;
  final bool hermesHud;
  final int pages;
  final bool foreground;
  final String? agentStatus;

  int get level => cursor.level;
  String? get slot => cursor.slot;
  bool get pinned => cursor.pinned;
  bool get isAgentChat => cursor.isAgentChat;

  String get inputHint {
    if (isAgentChat) {
      final spatial = HaloSpatial(
        slot: cursor.slot,
        worker: cursor.worker,
        sessions: cursor.sessions,
      );
      return 'Message ${cursor.slot} / ${spatial.selectedRole}…';
    }
    return 'Talk to Hermes…';
  }

  HermesHaloViewState copyWith({
    HaloNavCursor? cursor,
    Uint8List? pngBytes,
    String? caption,
    String? breadcrumb,
    HaloSwarmSummary? summary,
    HaloHermesStatus? hermes,
    bool? hermesHud,
    int? pages,
    bool? foreground,
    String? agentStatus,
    bool clearImage = false,
    bool clearAgentStatus = false,
  }) {
    return HermesHaloViewState(
      cursor: cursor ?? this.cursor,
      pngBytes: clearImage ? null : (pngBytes ?? this.pngBytes),
      caption: caption ?? this.caption,
      breadcrumb: breadcrumb ?? this.breadcrumb,
      summary: summary ?? this.summary,
      hermes: hermes ?? this.hermes,
      hermesHud: hermesHud ?? this.hermesHud,
      pages: pages ?? this.pages,
      foreground: foreground ?? this.foreground,
      agentStatus: clearAgentStatus ? null : (agentStatus ?? this.agentStatus),
    );
  }
}
