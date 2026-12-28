import 'dart:convert';

import 'package:noa/features/local_hermes/models/hermes_a2ui_reply.dart';
import 'package:noa/features/local_hermes/models/hermes_chat_message.dart';

/// Extracts reply text (and optional buttons) from a Hermes A2UI payload.
///
/// The bridge sends a JSON array of A2UI 1.0 messages. Reply text lives on
/// `components.body.text`. Extra button components are collected when present.
HermesA2uiReply? parseHermesA2uiReply(Object? raw) {
  final decoded = _decode(raw);
  if (decoded == null) {
    return null;
  }

  if (decoded is List) {
    return _parseBatch(decoded);
  }
  if (decoded is Map) {
    final map = Map<String, dynamic>.from(decoded);
    final type = map['@type'] as String?;
    if (type == 'updateComponents' || map.containsKey('components')) {
      return _parseBatch([map]);
    }
  }
  return null;
}

Object? _decode(Object? raw) {
  if (raw == null) {
    return null;
  }
  if (raw is String) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return null;
    }
    try {
      return jsonDecode(trimmed);
    } catch (_) {
      return null;
    }
  }
  return raw;
}

HermesA2uiReply? _parseBatch(List<dynamic> batch) {
  String? surfaceId;
  Map<String, dynamic>? components;

  for (final item in batch) {
    if (item is! Map) {
      continue;
    }
    final map = Map<String, dynamic>.from(item);
    final type = map['@type'] as String?;
    final sid = map['surfaceId'] as String?;
    if (sid != null && sid.isNotEmpty) {
      surfaceId ??= sid;
    }
    if (type == 'createSurface' && sid != null) {
      surfaceId = sid;
    }
    if (type == 'updateComponents' || map['components'] is Map) {
      final rawComponents = map['components'];
      if (rawComponents is Map) {
        components = Map<String, dynamic>.from(rawComponents);
        if (sid != null) {
          surfaceId = sid;
        }
      }
    }
  }

  if (components == null) {
    return null;
  }

  final text = _replyText(components);
  if (text == null) {
    return null;
  }

  final resolvedSurface = surfaceId ?? 'surf-unknown';
  return HermesA2uiReply(
    text: text,
    surfaceId: resolvedSurface,
    buttons: _buttons(components, resolvedSurface),
  );
}

String? _replyText(Map<String, dynamic> components) {
  final body = components['body'];
  if (body is Map) {
    final text = body['text'];
    if (text is String && text.isNotEmpty) {
      return text;
    }
  }

  // Fallback: first Text component that is not the heading.
  for (final entry in components.entries) {
    if (entry.key == 'title' || entry.key == 'card') {
      continue;
    }
    final value = entry.value;
    if (value is! Map) {
      continue;
    }
    final component = value['component'] as String?;
    final text = value['text'];
    if ((component == 'Text' || component == null) &&
        text is String &&
        text.isNotEmpty) {
      return text;
    }
  }
  return null;
}

List<HermesChatButton> _buttons(
  Map<String, dynamic> components,
  String surfaceId,
) {
  final buttons = <HermesChatButton>[];
  final seen = <String>{};

  for (final entry in components.entries) {
    final value = entry.value;
    if (value is! Map) {
      continue;
    }
    final component = (value['component'] as String?) ?? '';
    if (component != 'Button' && component != 'button') {
      continue;
    }
    final label = _buttonLabel(value, components);
    if (label == null || label.isEmpty || !seen.add(label)) {
      continue;
    }
    buttons.add(HermesChatButton(label: label, surfaceId: surfaceId));
  }
  return buttons;
}

String? _buttonLabel(Map<dynamic, dynamic> button, Map<String, dynamic> all) {
  final direct = button['text'] ?? button['label'];
  if (direct is String && direct.isNotEmpty) {
    return direct;
  }
  final child = button['child'] ?? button['labelChild'];
  if (child is String) {
    final childComponent = all[child];
    if (childComponent is Map) {
      final text = childComponent['text'] ?? childComponent['label'];
      if (text is String && text.isNotEmpty) {
        return text;
      }
    }
  }
  final children = button['children'];
  if (children is List) {
    for (final id in children) {
      if (id is! String) {
        continue;
      }
      final childComponent = all[id];
      if (childComponent is Map) {
        final text = childComponent['text'] ?? childComponent['label'];
        if (text is String && text.isNotEmpty) {
          return text;
        }
      }
    }
  }
  return null;
}
