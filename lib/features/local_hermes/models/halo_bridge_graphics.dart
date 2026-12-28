import 'dart:convert';
import 'dart:typed_data';

import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';
import 'package:noa/features/local_hermes/models/halo_spatial.dart';

class HaloHermesStatus {
  const HaloHermesStatus({this.state = 'idle', this.unread = 0});

  final String state;
  final int unread;
}

class HaloSwarmSummary {
  const HaloSwarmSummary({
    this.attention = 0,
    this.decisions = 0,
    this.attentionDetail = const [],
  });

  final int attention;
  final int decisions;
  final List<Object?> attentionDetail;
}

class HaloImageMessage {
  const HaloImageMessage({
    required this.view,
    required this.pngBytes,
    this.mime = 'image/png',
    this.width = 256,
    this.height = 256,
    this.caption,
    this.summary = const HaloSwarmSummary(),
    this.hermes = const HaloHermesStatus(),
    this.slots = const [],
    this.spatial = const HaloSpatial(),
    this.hermesHud = false,
  });

  final HaloAmbientView view;
  final Uint8List pngBytes;
  final String mime;
  final int width;
  final int height;
  final String? caption;
  final HaloSwarmSummary summary;
  final HaloHermesStatus hermes;
  final List<String> slots;
  final HaloSpatial spatial;
  final bool hermesHud;
}

class HaloViewMessage {
  const HaloViewMessage({
    required this.view,
    this.reason,
    this.summary = const HaloSwarmSummary(),
    this.hermes = const HaloHermesStatus(),
  });

  final HaloAmbientView view;
  final String? reason;
  final HaloSwarmSummary summary;
  final HaloHermesStatus hermes;
}

HaloImageMessage? parseHaloImageMessage(Object? raw) {
  if (raw is! Map) {
    return null;
  }
  final map = Map<String, dynamic>.from(raw);
  if (map['@type'] != 'halo_image') {
    return null;
  }
  final view = parseHaloAmbientView(map['view']) ?? HaloAmbientView.swarm;
  final data = map['data'];
  if (data is! String) {
    return null;
  }
  final slots = readHaloSlots(map);
  final spatial = parseHaloSpatial(map['spatial'], fallbackSlots: slots);
  final hermesHud = spatial.hermesHud || data.isEmpty;
  try {
    final bytes = data.isEmpty ? Uint8List(0) : base64Decode(data);
    if (bytes.isEmpty && !hermesHud) {
      return null;
    }
    return HaloImageMessage(
      view: view,
      pngBytes: bytes,
      mime: map['mime'] as String? ?? 'image/png',
      width: _asInt(map['width']) ?? 256,
      height: _asInt(map['height']) ?? 256,
      caption: map['caption'] as String?,
      summary: parseHaloSwarmSummary(map['summary']),
      hermes: parseHaloHermesStatus(map['hermes']),
      slots: slots.isNotEmpty ? slots : spatial.slots,
      spatial: spatial,
      hermesHud: hermesHud,
    );
  } catch (_) {
    return null;
  }
}

HaloViewMessage? parseHaloViewMessage(Object? raw) {
  if (raw is! Map) {
    return null;
  }
  final map = Map<String, dynamic>.from(raw);
  if (map['@type'] != 'halo_view') {
    return null;
  }
  final view = parseHaloAmbientView(map['view']);
  if (view == null) {
    return null;
  }
  return HaloViewMessage(
    view: view,
    reason: map['reason'] as String?,
    summary: parseHaloSwarmSummary(map['summary']),
    hermes: parseHaloHermesStatus(map['hermes']),
  );
}

HaloSwarmSummary parseHaloSwarmSummary(Object? raw) {
  if (raw is! Map) {
    return const HaloSwarmSummary();
  }
  final map = Map<String, dynamic>.from(raw);
  final detail = map['attention_detail'];
  return HaloSwarmSummary(
    attention: _asInt(map['attention']) ?? 0,
    decisions: _asInt(map['decisions']) ?? 0,
    attentionDetail: detail is List ? List<Object?>.from(detail) : const [],
  );
}

HaloHermesStatus parseHaloHermesStatus(Object? raw) {
  if (raw is! Map) {
    return const HaloHermesStatus();
  }
  final map = Map<String, dynamic>.from(raw);
  return HaloHermesStatus(
    state: map['state'] as String? ?? 'idle',
    unread: _asInt(map['unread']) ?? 0,
  );
}

int? _asInt(Object? value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value);
  }
  return null;
}
