import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

void main() {
  test('parses spatial halo_image and prefers top-level slots', () {
    final image = parseHaloImageMessage({
      '@type': 'halo_image',
      'view': 'swarm',
      'mime': 'image/png',
      'width': 256,
      'height': 256,
      'data': _png,
      'caption': 'agents',
      'slots': ['hermes', 'agents'],
      'spatial': {
        'level': 1,
        'slot': 'agents',
        'slots': ['ignored'],
        'worker': 0,
        'pinned': false,
        'hermes_hud': false,
        'breadcrumb': 'agents',
        'sessions': [
          {'role': 'manager', 'name': 'mgr'},
        ],
      },
      'summary': {'attention': 2, 'decisions': 1},
      'hermes': {'state': 'idle', 'unread': 0},
    });
    expect(image, isNotNull);
    expect(image!.pngBytes, base64Decode(_png));
    expect(image.slots, ['hermes', 'agents']);
    expect(image.spatial.slot, 'agents');
    expect(image.spatial.sessions.single.role, 'manager');
  });

  test('accepts empty data when spatial.hermes_hud is true', () {
    final image = parseHaloImageMessage({
      '@type': 'halo_image',
      'view': 'hermes',
      'data': '',
      'spatial': {
        'level': 2,
        'slot': 'hermes',
        'hermes_hud': true,
        'breadcrumb': 'hermes',
      },
    });
    expect(image, isNotNull);
    expect(image!.hermesHud, isTrue);
    expect(image.pngBytes, isEmpty);
  });

  test('reads slots from spatial when top-level slots are missing', () {
    final image = parseHaloImageMessage({
      '@type': 'halo_image',
      'data': _png,
      'spatial': {
        'level': 1,
        'slots': ['hermes', 'codespyglass'],
      },
    });
    expect(image!.slots, ['hermes', 'codespyglass']);
  });
}
