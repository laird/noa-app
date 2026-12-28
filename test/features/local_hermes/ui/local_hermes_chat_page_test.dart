import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:noa/features/local_hermes/models/hermes_connection_status.dart';
import 'package:noa/features/local_hermes/providers/local_hermes_providers.dart';
import 'package:noa/features/local_hermes/services/hermes_bridge_client.dart';
import 'package:noa/features/local_hermes/services/hermes_health_check.dart';
import 'package:noa/features/local_hermes/services/hermes_settings_store.dart';
import 'package:noa/features/local_hermes/services/hermes_socket.dart';
import 'package:noa/features/local_hermes/ui/pages/local_hermes_chat_page.dart';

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
  Future<void> pumpChat(
    WidgetTester tester, {
    required HermesBridgeClient client,
    required MemoryHermesSettingsStore store,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          localHermesStandaloneLaunchProvider.overrideWithValue(true),
          hermesSettingsStoreProvider.overrideWithValue(store),
          hermesBridgeClientProvider.overrideWithValue(client),
          hermesHealthCheckerProvider.overrideWithValue(
            (url) async => const HermesHealthResult(
              ok: true,
              message: 'Bridge is healthy',
            ),
          ),
        ],
        child: const MaterialApp(home: LocalHermesChatPage()),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));
  }

  testWidgets('shows connection status, history, and thinking after send', (
    tester,
  ) async {
    final socket = _FakeSocket();
    final client = HermesBridgeClient(
      pingInterval: const Duration(hours: 1),
      connector: (uri, {headers = const {}}) async => socket,
    );
    addTearDown(client.dispose);

    final store = MemoryHermesSettingsStore(token: 'test-token');
    await pumpChat(tester, client: client, store: store);

    expect(find.byKey(const Key('hermes_connection_status')), findsOneWidget);
    expect(find.text(HermesConnectionStatus.connected.label), findsOneWidget);

    socket.emit({
      '@type': 'history',
      'messages': [
        {'id': 2, 'role': 'assistant', 'content': 'Earlier reply'},
        {'id': 1, 'role': 'user', 'content': 'Earlier ask'},
      ],
    });
    await tester.pump();
    await tester.pump();

    expect(find.text('Earlier ask'), findsOneWidget);
    expect(find.text('Earlier reply'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('hermes_chat_input')), 'Hello');
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('hermes_send_button')));
    await tester.tap(find.byKey(const Key('hermes_send_button')));
    await tester.pump();

    expect(find.text('Hello'), findsOneWidget);
    expect(find.byKey(const Key('hermes_thinking_label')), findsOneWidget);
    expect(find.text('thinking / running tools...'), findsOneWidget);

    socket.emit([
      {
        '@type': 'createSurface',
        'surfaceId': 'surf-1',
        'catalog': 'https://a2ui.org/specification/v1.0/basic/catalog.json',
      },
      {
        '@type': 'updateComponents',
        'surfaceId': 'surf-1',
        'components': {
          'card': {
            'component': 'Card',
            'children': ['title', 'body'],
          },
          'title': {'component': 'Heading', 'text': 'Hermes'},
          'body': {'component': 'Text', 'text': 'Hi there'},
        },
      },
      {'@type': 'beginRendering', 'surfaceId': 'surf-1'},
    ]);
    await tester.pump();
    await tester.pump();

    expect(find.text('Hi there'), findsOneWidget);
    expect(find.byKey(const Key('hermes_thinking_label')), findsNothing);
  });

  testWidgets('auth error asks the user to check the token', (tester) async {
    final client = HermesBridgeClient(
      connector: (uri, {headers = const {}}) async {
        throw Exception('HTTP status code: 401 unauthorized');
      },
    );
    addTearDown(client.dispose);

    final store = MemoryHermesSettingsStore(token: 'bad-token');
    await pumpChat(tester, client: client, store: store);
    await tester.pump();

    expect(find.text(HermesConnectionStatus.authError.label), findsOneWidget);
    expect(find.byKey(const Key('hermes_connection_error')), findsOneWidget);
    expect(find.textContaining('Check the token'), findsOneWidget);
  });

  testWidgets('settings sheet can test the health endpoint', (tester) async {
    final socket = _FakeSocket();
    final client = HermesBridgeClient(
      pingInterval: const Duration(hours: 1),
      connector: (uri, {headers = const {}}) async => socket,
    );
    addTearDown(client.dispose);

    await pumpChat(
      tester,
      client: client,
      store: MemoryHermesSettingsStore(token: 'test-token'),
    );

    await tester.tap(find.byKey(const Key('hermes_settings_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('hermes_ws_url_field')), findsOneWidget);

    await tester.tap(find.byKey(const Key('hermes_test_connection')));
    await tester.pump();
    await tester.pump();
    expect(find.text('Bridge is healthy'), findsOneWidget);
  });

  testWidgets('load older requests history with before_id', (tester) async {
    final socket = _FakeSocket();
    final client = HermesBridgeClient(
      pingInterval: const Duration(hours: 1),
      connector: (uri, {headers = const {}}) async => socket,
    );
    addTearDown(client.dispose);

    await pumpChat(
      tester,
      client: client,
      store: MemoryHermesSettingsStore(token: 'test-token'),
    );

    socket.emit({
      '@type': 'history',
      'messages': [
        for (var i = 10; i >= 1; i--)
          {'id': i, 'role': i.isOdd ? 'user' : 'assistant', 'content': 'm$i'},
      ],
    });
    await tester.pump();
    await tester.pump();

    final loadOlder = find.byKey(const Key('hermes_load_older'));
    await tester.ensureVisible(loadOlder);
    await tester.pump();
    await tester.tap(loadOlder);
    await tester.pump();

    final historyRequests = socket.sent
        .map((frame) => jsonDecode(frame) as Map<String, dynamic>)
        .where((frame) => frame['@type'] == 'history_request')
        .toList();
    expect(historyRequests.last['before_id'], 1);
  });
}
