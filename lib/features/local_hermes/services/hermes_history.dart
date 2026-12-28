import 'package:noa/features/local_hermes/models/hermes_chat_message.dart';

/// Parses a `history` payload. The bridge sends newest first.
List<HermesChatMessage> parseHermesHistoryMessages(Object? raw) {
  if (raw is! Map) {
    return const [];
  }
  final messages = raw['messages'];
  if (messages is! List) {
    return const [];
  }

  final parsed = <HermesChatMessage>[];
  for (final item in messages) {
    if (item is! Map) {
      continue;
    }
    final map = Map<String, dynamic>.from(item);
    final id = _asInt(map['id']);
    final role = _asRole(map['role']);
    final content = map['content'];
    if (id == null || role == null || content is! String) {
      continue;
    }
    parsed.add(
      HermesChatMessage(
        id: id,
        role: role,
        content: content,
        timestamp: _asTimestamp(map['timestamp']),
      ),
    );
  }
  return parsed;
}

/// Bridge history is newest first; the thread is chronological.
List<HermesChatMessage> chronologicalHermesHistory(
  List<HermesChatMessage> newestFirst,
) {
  return newestFirst.reversed.toList(growable: false);
}

/// Oldest loaded history id, used as `before_id` for the next page.
int? oldestHermesHistoryId(List<HermesChatMessage> chronological) {
  for (final message in chronological) {
    if (!message.isLocal && message.id > 0) {
      return message.id;
    }
  }
  return null;
}

/// Prepends an older page (newest first from the server) onto the thread.
List<HermesChatMessage> prependOlderHermesHistory({
  required List<HermesChatMessage> currentChronological,
  required List<HermesChatMessage> olderNewestFirst,
}) {
  final olderChronological = chronologicalHermesHistory(olderNewestFirst);
  final seen = <int>{
    for (final message in currentChronological)
      if (message.id > 0) message.id,
  };
  final uniqueOlder = [
    for (final message in olderChronological)
      if (message.id <= 0 || seen.add(message.id)) message,
  ];
  return [...uniqueOlder, ...currentChronological];
}

/// Replaces server-backed history while keeping unmatched local turns.
List<HermesChatMessage> mergeLatestHermesHistory({
  required List<HermesChatMessage> current,
  required List<HermesChatMessage> latestNewestFirst,
}) {
  final latest = chronologicalHermesHistory(latestNewestFirst);
  if (latest.isEmpty) {
    return current;
  }
  final latestIds = {for (final message in latest) message.id};
  final oldestLatestId = latest.first.id;
  final olderKept = [
    for (final message in current)
      if (!message.isLocal &&
          message.id > 0 &&
          message.id < oldestLatestId &&
          !latestIds.contains(message.id))
        message,
  ];
  final localKept = [
    for (final message in current)
      if (message.isLocal &&
          !_alreadyInHistory(message, latest) &&
          !_alreadyInHistory(message, olderKept))
        message,
  ];
  return [...olderKept, ...latest, ...localKept];
}

bool _alreadyInHistory(
  HermesChatMessage local,
  List<HermesChatMessage> history,
) {
  for (final message in history) {
    if (message.role == local.role && message.content == local.content) {
      return true;
    }
  }
  return false;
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

HermesChatRole? _asRole(Object? value) {
  if (value == 'user') {
    return HermesChatRole.user;
  }
  if (value == 'assistant') {
    return HermesChatRole.assistant;
  }
  return null;
}

DateTime? _asTimestamp(Object? value) {
  if (value is int) {
    // Seconds vs milliseconds.
    if (value > 9999999999) {
      return DateTime.fromMillisecondsSinceEpoch(value, isUtc: true);
    }
    return DateTime.fromMillisecondsSinceEpoch(value * 1000, isUtc: true);
  }
  if (value is num) {
    return _asTimestamp(value.toInt());
  }
  if (value is String) {
    return DateTime.tryParse(value);
  }
  return null;
}
