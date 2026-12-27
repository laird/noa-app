import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/hermes_connection_status.dart';
import 'package:noa/features/local_hermes/providers/hermes_chat_provider.dart';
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
  test('loads history newest-first and displays chronological order', () async {
    final socket = _FakeSocket();
    final client = HermesBridgeClient(
      pingInterval: const Duration(hours: 1),
      connector: (uri, {headers = const {}}) async => socket,
    );
    final store = MemoryHermesSettingsStore(token: 'test-token');
    final container = ProviderContainer(
      overrides: [
        hermesBridgeClientProvider.overrideWithValue(client),
        hermesSettingsStoreProvider.overrideWithValue(store),
      ],
    );
    addTearDown(() {
      container.dispose();
      client.dispose();
    });

    await container.read(hermesChatProvider.notifier).start();
    await Future<void>.delayed(Duration.zero);
    expect(
      container.read(hermesChatProvider).status,
      HermesConnectionStatus.connected,
    );

    socket.emit({
      '@type': 'history',
      'messages': [
        {'id': 3, 'role': 'assistant', 'content': 'c'},
        {'id': 2, 'role': 'user', 'content': 'b'},
        {'id': 1, 'role': 'assistant', 'content': 'a'},
      ],
    });
    await Future<void>.delayed(Duration.zero);

    expect(container.read(hermesChatProvider).messages.map((m) => m.content), [
      'a',
      'b',
      'c',
    ]);
  });

  test('missing token surfaces an auth error without connecting', () async {
    var connected = false;
    final client = HermesBridgeClient(
      connector: (uri, {headers = const {}}) async {
        connected = true;
        return _FakeSocket();
      },
    );
    final container = ProviderContainer(
      overrides: [
        hermesBridgeClientProvider.overrideWithValue(client),
        hermesSettingsStoreProvider.overrideWithValue(
          MemoryHermesSettingsStore(),
        ),
      ],
    );
    addTearDown(() {
      container.dispose();
      client.dispose();
    });

    await container.read(hermesChatProvider.notifier).start();
    expect(connected, isFalse);
    expect(
      container.read(hermesChatProvider).status,
      HermesConnectionStatus.authError,
    );
    expect(
      container.read(hermesChatProvider).errorMessage,
      contains('bridge token'),
    );
  });
}
