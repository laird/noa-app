import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/providers/hermes_chat_provider.dart';
import 'package:noa/features/local_hermes/providers/hermes_halo_view_provider.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_providers.dart';
import 'package:noa/features/local_hermes/services/hermes_bridge_client.dart';
import 'package:noa/features/local_hermes/services/hermes_settings_store.dart';
import 'package:noa/features/local_hermes/services/hermes_socket.dart';

class _FakeSocket implements HermesSocket {
  final _controller = StreamController<dynamic>.broadcast();
  final sent = <String>[];

  @override
  Stream<dynamic> get messages => _controller.stream;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  void send(String data) => sent.add(data);

  @override
  Future<void> close() async {
    await _controller.close();
  }

  void emit(Object payload) {
    _controller.add(jsonEncode(payload));
  }
}

void main() {
  const png =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==';

  test('connect sends halo_nav and adopts the first level 1 slot', () async {
    final socket = _FakeSocket();
    final client = HermesBridgeClient(
      pingInterval: const Duration(hours: 1),
      connector: (uri, {headers = const {}}) async => socket,
    );
    final container = ProviderContainer(
      overrides: [
        hermesBridgeClientProvider.overrideWithValue(client),
        hermesSettingsStoreProvider.overrideWithValue(
          MemoryHermesSettingsStore(token: 'test-token'),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      client.dispose();
    });

    await container.read(hermesChatProvider.notifier).start();
    await Future<void>.delayed(Duration.zero);

    final nav = socket.sent
        .map((frame) => jsonDecode(frame) as Map<String, dynamic>)
        .firstWhere((frame) => frame['@type'] == 'halo_nav');
    expect(nav['level'], 1);
    expect(nav.containsKey('slot'), isFalse);

    socket.emit({
      '@type': 'halo_image',
      'data': png,
      'slots': ['hermes', 'agents'],
      'spatial': {
        'level': 1,
        'slot': 'agents',
        'worker': 0,
        'pinned': false,
        'breadcrumb': 'agents',
      },
    });
    await Future<void>.delayed(Duration.zero);

    final view = container.read(hermesHaloViewProvider);
    expect(view.slot, 'agents');
    expect(view.cursor.slots, ['hermes', 'agents']);
    expect(view.breadcrumb, 'agents');
  });

  test('level 3 send uses agent_input and records the result', () async {
    final socket = _FakeSocket();
    final client = HermesBridgeClient(
      pingInterval: const Duration(hours: 1),
      connector: (uri, {headers = const {}}) async => socket,
    );
    final container = ProviderContainer(
      overrides: [
        hermesBridgeClientProvider.overrideWithValue(client),
        hermesSettingsStoreProvider.overrideWithValue(
          MemoryHermesSettingsStore(token: 'test-token'),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      client.dispose();
    });

    await container.read(hermesChatProvider.notifier).start();
    await Future<void>.delayed(Duration.zero);
    socket.emit({
      '@type': 'halo_image',
      'data': png,
      'spatial': {
        'level': 3,
        'slot': 'agents',
        'worker': 0,
        'page': 2,
        'pages': 3,
        'sessions': [
          {'role': 'manager'},
        ],
        'breadcrumb': 'agents / manager',
      },
    });
    await Future<void>.delayed(Duration.zero);

    await container.read(hermesChatProvider.notifier).sendText('ship it');
    final agent = socket.sent
        .map((frame) => jsonDecode(frame) as Map<String, dynamic>)
        .lastWhere((frame) => frame['@type'] == 'agent_input');
    expect(agent['project'], 'agents');
    expect(agent['role'], 'manager');
    expect(agent['text'], 'ship it');

    socket.emit({
      '@type': 'agent_input_result',
      'ok': true,
      'project': 'agents',
      'role': 'manager',
      'detail': 'queued',
    });
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(hermesHaloViewProvider).agentStatus,
      contains('queued'),
    );
  });
}
