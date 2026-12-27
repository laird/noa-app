import 'dart:typed_data';

import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';
import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';

class HermesHaloViewState {
  const HermesHaloViewState({
    this.view = HaloAmbientView.swarm,
    this.pngBytes,
    this.caption,
    this.summary = const HaloSwarmSummary(),
    this.hermes = const HaloHermesStatus(),
    this.foreground = true,
  });

  final HaloAmbientView view;
  final Uint8List? pngBytes;
  final String? caption;
  final HaloSwarmSummary summary;
  final HaloHermesStatus hermes;
  final bool foreground;

  int get swarmBadge => summary.attention + summary.decisions;
  int get hermesBadge => hermes.unread;

  HermesHaloViewState copyWith({
    HaloAmbientView? view,
    Uint8List? pngBytes,
    String? caption,
    HaloSwarmSummary? summary,
    HaloHermesStatus? hermes,
    bool? foreground,
    bool clearImage = false,
  }) {
    return HermesHaloViewState(
      view: view ?? this.view,
      pngBytes: clearImage ? null : (pngBytes ?? this.pngBytes),
      caption: clearImage ? null : (caption ?? this.caption),
      summary: summary ?? this.summary,
      hermes: hermes ?? this.hermes,
      foreground: foreground ?? this.foreground,
    );
  }
}
