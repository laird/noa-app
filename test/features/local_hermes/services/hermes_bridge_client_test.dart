import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/models/hermes_connection_status.dart';
import 'package:noa/features/local_hermes/services/hermes_bridge_client.dart';
import 'package:noa/features/local_hermes/services/hermes_socket.dart';

class FakeHermesSocket implements HermesSocket {
  FakeHermesSocket();

  final _controller = StreamController<dynamic>.broadcast();
  final sent = <String>[];
  bool closed = false;

  @override
  Stream<dynamic> get messages => _controller.stream;

  @override
  Future<void> get ready => Future<void>.value();

  @override
  void send(String data) {
    sent.add(data);
  }

  @override
  Future<void> close() async {
    closed = true;
    await _controller.close();
  }

  void emit(Object payload) {
    _controller.add(payload is String ? payload : jsonEncode(payload));
  }

  void drop() {
    _controller.close();
  }
}

void main() {
  test(
    'connects with token query and Bearer header, then sends user_text',
    () async {
      late Uri connectedUri;
      late Map<String, String> connectedHeaders;
      final socket = FakeHermesSocket();

      final client = HermesBridgeClient(
        connector: (uri, {headers = const {}}) async {
          connectedUri = uri;
          connectedHeaders = headers;
          return socket;
        },
      );
      addTearDown(client.dispose);

      await client.connect(
        wsUrl: 'wss://nuc-1.tail04f2b7.ts.net/ws',
        token: 'test-token',
      );

      expect(client.status, HermesConnectionStatus.connected);
      expect(connectedUri.queryParameters['token'], 'test-token');
      expect(connectedHeaders['Authorization'], 'Bearer test-token');

      client.sendUserText('hello');
      expect(jsonDecode(socket.sent.single), {
        '@type': 'user_text',
        'text': 'hello',
      });
    },
  );

  test('HTTP 401 handshake becomes authError and does not reconnect', () async {
    var attempts = 0;
    final client = HermesBridgeClient(
      reconnectMinDelay: const Duration(milliseconds: 10),
      connector: (uri, {headers = const {}}) async {
        attempts++;
        throw Exception('HTTP status code: 401 unauthorized');
      },
    );
    addTearDown(client.dispose);

    await client.connect(
      wsUrl: 'wss://nuc-1.tail04f2b7.ts.net/ws',
      token: 'bad-token',
    );

    expect(client.status, HermesConnectionStatus.authError);
    await Future<void>.delayed(const Duration(milliseconds: 40));
    expect(attempts, 1);
  });

  test('reconnects with backoff after the socket drops', () async {
    var attempts = 0;
    FakeHermesSocket? current;
    final client = HermesBridgeClient(
      pingInterval: const Duration(hours: 1),
      reconnectMinDelay: const Duration(milliseconds: 20),
      reconnectMaxDelay: const Duration(milliseconds: 80),
      connector: (uri, {headers = const {}}) async {
        attempts++;
        current = FakeHermesSocket();
        return current!;
      },
    );
    addTearDown(client.dispose);

    await client.connect(
      wsUrl: 'wss://nuc-1.tail04f2b7.ts.net/ws',
      token: 'test-token',
    );
    expect(client.status, HermesConnectionStatus.connected);
    expect(attempts, 1);

    current!.drop();
    await Future<void>.delayed(Duration.zero);
    expect(client.status, HermesConnectionStatus.reconnecting);

    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(attempts, 2);
    expect(client.status, HermesConnectionStatus.connected);
  });

  test('sends ping keepalive while connected', () {
    fakeAsync((async) {
      final socket = FakeHermesSocket();
      final client = HermesBridgeClient(
        pingInterval: const Duration(seconds: 5),
        connector: (uri, {headers = const {}}) async => socket,
      );

      unawaited(
        client.connect(
          wsUrl: 'wss://nuc-1.tail04f2b7.ts.net/ws',
          token: 'test-token',
        ),
      );
      async.flushMicrotasks();
      expect(socket.sent, isEmpty);

      async.elapse(const Duration(seconds: 5));
      expect(jsonDecode(socket.sent.single), {'@type': 'ping'});

      client.dispose();
    });
  });

  test('history_request can include before_id', () async {
    final socket = FakeHermesSocket();
    final client = HermesBridgeClient(
      connector: (uri, {headers = const {}}) async => socket,
    );
    addTearDown(client.dispose);

    await client.connect(
      wsUrl: 'wss://nuc-1.tail04f2b7.ts.net/ws',
      token: 'test-token',
    );
    client.requestHistory();
    client.requestHistory(beforeId: 42);
    expect(jsonDecode(socket.sent[0]), {'@type': 'history_request'});
    expect(jsonDecode(socket.sent[1]), {
      '@type': 'history_request',
      'before_id': 42,
    });
  });

  test('sends halo_nav and agent_input', () async {
    final socket = FakeHermesSocket();
    final client = HermesBridgeClient(
      connector: (uri, {headers = const {}}) async => socket,
    );
    addTearDown(client.dispose);

    await client.connect(
      wsUrl: 'wss://nuc-1.tail04f2b7.ts.net/ws',
      token: 'test-token',
    );
    client.sendHaloNav({
      '@type': 'halo_nav',
      'subscribe': true,
      'level': 1,
      'worker': 0,
      'pinned': false,
    });
    client.sendAgentInput(project: 'agents', role: 'manager', text: 'hello');
    expect(jsonDecode(socket.sent[0]), {
      '@type': 'halo_nav',
      'subscribe': true,
      'level': 1,
      'worker': 0,
      'pinned': false,
    });
    expect(jsonDecode(socket.sent[1]), {
      '@type': 'agent_input',
      'project': 'agents',
      'role': 'manager',
      'text': 'hello',
    });
  });

  test('forwards inbound JSON and swallows pong', () async {
    final socket = FakeHermesSocket();
    final client = HermesBridgeClient(
      connector: (uri, {headers = const {}}) async => socket,
    );
    addTearDown(client.dispose);

    final inbound = <Object?>[];
    final sub = client.inboundStream.listen(inbound.add);
    addTearDown(sub.cancel);

    await client.connect(
      wsUrl: 'wss://nuc-1.tail04f2b7.ts.net/ws',
      token: 'test-token',
    );
    socket.emit({'@type': 'pong'});
    socket.emit({
      '@type': 'history',
      'messages': [
        {'id': 1, 'role': 'user', 'content': 'hi'},
      ],
    });
    await Future<void>.delayed(Duration.zero);

    expect(inbound, hasLength(1));
    expect((inbound.single as Map)['@type'], 'history');
  });
}
