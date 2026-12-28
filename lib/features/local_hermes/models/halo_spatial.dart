/// One manager or worker session on a swarm at Level 2 / 3.
class HaloSpatialSession {
  const HaloSpatialSession({required this.role, this.name, this.state});

  final String role;
  final String? name;
  final String? state;
}

/// Server `spatial` payload on a `halo_image` frame.
class HaloSpatial {
  const HaloSpatial({
    this.level = 1,
    this.slot,
    this.slots = const [],
    this.worker = 0,
    this.sessions = const [],
    this.breadcrumb = '',
    this.pinned = false,
    this.hermesHud = false,
    this.page,
    this.pages,
  });

  final int level;
  final String? slot;
  final List<String> slots;
  final int worker;
  final List<HaloSpatialSession> sessions;
  final String breadcrumb;
  final bool pinned;
  final bool hermesHud;
  final int? page;
  final int? pages;

  bool get isHermesSlot => slot == 'hermes';
  bool get isAgentChat => level == 3 && slot != null && slot != 'hermes';

  String get selectedRole {
    if (sessions.isEmpty) {
      return worker <= 0 ? 'manager' : 'worker-$worker';
    }
    final index = worker.clamp(0, sessions.length - 1);
    return sessions[index].role;
  }
}

/// Local navigation intent before the next `halo_nav` send.
class HaloNavCursor {
  const HaloNavCursor({
    this.level = 1,
    this.slot,
    this.worker = 0,
    this.pinned = false,
    this.page,
    this.slots = const [],
    this.sessions = const [],
  });

  final int level;
  final String? slot;
  final int worker;
  final bool pinned;
  final int? page;
  final List<String> slots;
  final List<HaloSpatialSession> sessions;

  bool get slotUnset => slot == null || slot!.isEmpty;
  bool get isHermesHud => level == 2 && slot == 'hermes';
  bool get isAgentChat => level == 3 && slot != null && slot != 'hermes';

  HaloNavCursor copyWith({
    int? level,
    String? slot,
    int? worker,
    bool? pinned,
    int? page,
    List<String>? slots,
    List<HaloSpatialSession>? sessions,
    bool clearSlot = false,
    bool clearPage = false,
  }) {
    return HaloNavCursor(
      level: level ?? this.level,
      slot: clearSlot ? null : (slot ?? this.slot),
      worker: worker ?? this.worker,
      pinned: pinned ?? this.pinned,
      page: clearPage ? null : (page ?? this.page),
      slots: slots ?? this.slots,
      sessions: sessions ?? this.sessions,
    );
  }
}

HaloSpatial parseHaloSpatial(
  Object? raw, {
  List<String> fallbackSlots = const [],
}) {
  if (raw is! Map) {
    return HaloSpatial(slots: fallbackSlots);
  }
  final map = Map<String, dynamic>.from(raw);
  final slots = _stringList(map['slots']);
  return HaloSpatial(
    level: (_asInt(map['level']) ?? 1).clamp(0, 3),
    slot: map['slot'] as String?,
    slots: slots.isNotEmpty ? slots : fallbackSlots,
    worker: _asInt(map['worker']) ?? 0,
    sessions: _sessions(map['sessions']),
    breadcrumb: map['breadcrumb'] as String? ?? '',
    pinned: map['pinned'] == true,
    hermesHud: map['hermes_hud'] == true,
    page: _asInt(map['page']),
    pages: _asInt(map['pages']),
  );
}

List<String> readHaloSlots(Map<String, dynamic> message) {
  final top = _stringList(message['slots']);
  if (top.isNotEmpty) {
    return top;
  }
  final spatial = message['spatial'];
  if (spatial is Map) {
    return _stringList(spatial['slots']);
  }
  return const [];
}

HaloNavCursor adoptSpatial(HaloNavCursor local, HaloSpatial spatial) {
  return HaloNavCursor(
    level: spatial.level,
    slot: spatial.slot ?? local.slot,
    worker: spatial.worker,
    pinned: spatial.pinned,
    page: spatial.page ?? local.page,
    slots: spatial.slots.isNotEmpty ? spatial.slots : local.slots,
    sessions: spatial.sessions.isNotEmpty ? spatial.sessions : local.sessions,
  );
}

HaloNavCursor lookUp(HaloNavCursor cursor) {
  if (cursor.level >= 3) {
    return cursor;
  }
  if (cursor.level == 2 && cursor.slot == 'hermes') {
    return cursor;
  }
  final nextLevel = cursor.level + 1;
  return cursor.copyWith(
    level: nextLevel,
    page: nextLevel == 3 ? -1 : cursor.page,
    clearPage: nextLevel != 3,
  );
}

HaloNavCursor lookDown(HaloNavCursor cursor) {
  if (cursor.pinned && cursor.level > 0) {
    return cursor;
  }
  if (cursor.level <= 0) {
    return cursor;
  }
  return cursor.copyWith(
    level: cursor.level - 1,
    worker: cursor.level - 1 < 2 ? 0 : cursor.worker,
    clearPage: true,
  );
}

HaloNavCursor togglePin(HaloNavCursor cursor) {
  return cursor.copyWith(pinned: !cursor.pinned);
}

HaloNavCursor moveHorizontal(HaloNavCursor cursor, {required bool right}) {
  if (cursor.level == 1) {
    return _shiftSlot(cursor, right: right);
  }
  if (cursor.level == 2 && cursor.slot != 'hermes') {
    return _shiftWorker(cursor, right: right);
  }
  if (cursor.level == 3 || cursor.isHermesHud) {
    final current = cursor.page ?? 0;
    final next = right ? current + 1 : current - 1;
    return cursor.copyWith(page: next < 0 ? 0 : next);
  }
  return cursor;
}

HaloNavCursor cursorOnHermesHud(HaloNavCursor cursor) {
  return cursor.copyWith(level: 2, slot: 'hermes', worker: 0, clearPage: true);
}

Map<String, Object?> haloNavPayload(
  HaloNavCursor cursor, {
  bool subscribe = true,
}) {
  return {
    '@type': 'halo_nav',
    'subscribe': subscribe,
    'level': cursor.level,
    if (cursor.slot != null && cursor.slot!.isNotEmpty) 'slot': cursor.slot,
    'worker': cursor.worker,
    'pinned': cursor.pinned,
    if (cursor.level == 3) 'page': cursor.page ?? -1,
  };
}

HaloNavCursor _shiftSlot(HaloNavCursor cursor, {required bool right}) {
  final slots = cursor.slots;
  if (slots.isEmpty) {
    return cursor;
  }
  final current = cursor.slot == null ? 0 : slots.indexOf(cursor.slot!);
  final index = current < 0 ? 0 : current;
  final next = right
      ? (index + 1) % slots.length
      : (index - 1 + slots.length) % slots.length;
  return cursor.copyWith(slot: slots[next], worker: 0);
}

HaloNavCursor _shiftWorker(HaloNavCursor cursor, {required bool right}) {
  final count = cursor.sessions.isEmpty ? 1 : cursor.sessions.length;
  final next = right
      ? (cursor.worker + 1) % count
      : (cursor.worker - 1 + count) % count;
  return cursor.copyWith(worker: next);
}

List<String> _stringList(Object? raw) {
  if (raw is! List) {
    return const [];
  }
  return [
    for (final item in raw)
      if (item is String && item.isNotEmpty) item,
  ];
}

List<HaloSpatialSession> _sessions(Object? raw) {
  if (raw is! List) {
    return const [];
  }
  final sessions = <HaloSpatialSession>[];
  for (final item in raw) {
    if (item is! Map) {
      continue;
    }
    final map = Map<String, dynamic>.from(item);
    final role = map['role'] as String? ?? map['name'] as String?;
    if (role == null || role.isEmpty) {
      continue;
    }
    sessions.add(
      HaloSpatialSession(
        role: role,
        name: map['name'] as String?,
        state: map['state'] as String?,
      ),
    );
  }
  return sessions;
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
