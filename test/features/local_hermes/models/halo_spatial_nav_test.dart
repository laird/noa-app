import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/halo_spatial.dart';

void main() {
  test('halo_nav payload starts at level 1 and omits unset slot', () {
    final payload = haloNavPayload(const HaloNavCursor());
    expect(payload, {
      '@type': 'halo_nav',
      'subscribe': true,
      'level': 1,
      'worker': 0,
      'pinned': false,
    });
    expect(payload.containsKey('slot'), isFalse);
  });

  test('look up drills L0 to L3 and look down walks back', () {
    var cursor = const HaloNavCursor(level: 0, slot: 'agents');
    cursor = lookUp(cursor);
    expect(cursor.level, 1);
    cursor = lookUp(cursor);
    expect(cursor.level, 2);
    cursor = lookUp(cursor);
    expect(cursor.level, 3);
    expect(cursor.page, -1);
    cursor = lookDown(cursor);
    expect(cursor.level, 2);
    cursor = lookDown(cursor);
    expect(cursor.level, 1);
    cursor = lookDown(cursor);
    expect(cursor.level, 0);
  });

  test('Hermes L1 drills to L2 HUD and does not enter L3', () {
    var cursor = const HaloNavCursor(level: 1, slot: 'hermes');
    cursor = lookUp(cursor);
    expect(cursor.level, 2);
    expect(cursor.isHermesHud, isTrue);
    cursor = lookUp(cursor);
    expect(cursor.level, 2);
  });

  test('pin blocks look down above level 0', () {
    const pinned = HaloNavCursor(level: 2, slot: 'agents', pinned: true);
    expect(lookDown(pinned).level, 2);
    expect(togglePin(pinned).pinned, isFalse);
  });

  test('L1 left/right walks slots and L2 walks workers', () {
    var cursor = const HaloNavCursor(
      level: 1,
      slot: 'hermes',
      slots: ['hermes', 'agents', 'codespyglass'],
    );
    cursor = moveHorizontal(cursor, right: true);
    expect(cursor.slot, 'agents');
    cursor = lookUp(cursor).copyWith(
      sessions: const [
        HaloSpatialSession(role: 'manager'),
        HaloSpatialSession(role: 'worker-1'),
      ],
    );
    cursor = moveHorizontal(cursor, right: true);
    expect(cursor.worker, 1);
  });

  test('adoptSpatial copies rendered level, slot, pin, and pages', () {
    const local = HaloNavCursor();
    final adopted = adoptSpatial(
      local,
      const HaloSpatial(
        level: 1,
        slot: 'agents',
        slots: ['hermes', 'agents'],
        worker: 0,
        pinned: false,
        breadcrumb: 'agents',
      ),
    );
    expect(adopted.slot, 'agents');
    expect(adopted.slots, ['hermes', 'agents']);
  });
}
