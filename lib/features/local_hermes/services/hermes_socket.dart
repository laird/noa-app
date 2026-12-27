import 'dart:async';

import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

/// Minimal socket surface so the Hermes client can be tested with a fake.
abstract class HermesSocket {
  Stream<dynamic> get messages;
  Future<void> get ready;
  void send(String data);
  Future<void> close();
}

typedef HermesSocketConnector = Future<HermesSocket> Function(
  Uri uri, {
  Map<String, String> headers,
});

/// Production connector: IO WebSocket with optional Bearer header.
Future<HermesSocket> connectHermesIoSocket(
  Uri uri, {
  Map<String, String> headers = const {},
}) async {
  final channel = IOWebSocketChannel.connect(
    uri,
    headers: headers.isEmpty ? null : headers,
  );
  return _IoHermesSocket(channel);
}

class _IoHermesSocket implements HermesSocket {
  _IoHermesSocket(this._channel);

  final WebSocketChannel _channel;

  @override
  Stream<dynamic> get messages => _channel.stream;

  @override
  Future<void> get ready => _channel.ready;

  @override
  void send(String data) {
    _channel.sink.add(data);
  }

  @override
  Future<void> close() async {
    await _channel.sink.close();
  }
}
