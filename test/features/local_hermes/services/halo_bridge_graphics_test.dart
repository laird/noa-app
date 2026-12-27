import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/halo_ambient_view.dart';
import 'package:noa/features/local_hermes/models/halo_bridge_graphics.dart';

const _png =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

void main() {
  test('parses halo_image PNG, caption, summary, and hermes status', () {
    final image = parseHaloImageMessage({
      '@type': 'halo_image',
      'view': 'swarm',
      'mime': 'image/png',
      'width': 256,
      'height': 256,
      'data': _png,
      'caption': '2 need attention',
      'summary': {
        'attention': 2,
        'decisions': 1,
        'attention_detail': ['a'],
      },
      'hermes': {'state': 'unread', 'unread': 3},
    });
    expect(image, isNotNull);
    expect(image!.view, HaloAmbientView.swarm);
    expect(image.pngBytes, base64Decode(_png));
    expect(image.caption, '2 need attention');
    expect(image.summary.attention, 2);
    expect(image.summary.decisions, 1);
    expect(image.hermes.unread, 3);
    expect(image.hermes.state, 'unread');
  });

  test('parses halo_view and rejects unknown views', () {
    final view = parseHaloViewMessage({
      '@type': 'halo_view',
      'view': 'managers',
      'reason': 'user',
      'hermes': {'state': 'busy', 'unread': 0},
      'summary': {'attention': 4, 'decisions': 0},
    });
    expect(view!.view, HaloAmbientView.managers);
    expect(view.reason, 'user');
    expect(view.summary.attention, 4);
    expect(
      parseHaloViewMessage({'@type': 'halo_view', 'view': 'other'}),
      isNull,
    );
    expect(
      parseHaloImageMessage({'@type': 'halo_image', 'view': 'swarm'}),
      isNull,
    );
  });

  test('view cycle is swarm → hermes → managers → swarm', () {
    expect(HaloAmbientView.swarm.next, HaloAmbientView.hermes);
    expect(HaloAmbientView.hermes.next, HaloAmbientView.managers);
    expect(HaloAmbientView.managers.next, HaloAmbientView.swarm);
  });
}
