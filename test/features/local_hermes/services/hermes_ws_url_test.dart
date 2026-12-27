import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/services/hermes_ws_url.dart';

void main() {
  test('adds token as a query parameter without dropping the path', () {
    final uri = HermesWsUrl.connectUri(
      'wss://nuc-1.tail04f2b7.ts.net/ws',
      token: 'secret-token',
    );
    expect(uri.scheme, 'wss');
    expect(uri.path, '/ws');
    expect(uri.queryParameters['token'], 'secret-token');
  });

  test('describe never includes the token', () {
    final uri = HermesWsUrl.connectUri(
      'wss://nuc-1.tail04f2b7.ts.net/ws',
      token: 'secret-token',
    );
    expect(HermesWsUrl.describe(uri), 'wss://nuc-1.tail04f2b7.ts.net/ws');
    expect(HermesWsUrl.describe(uri).contains('secret-token'), isFalse);
  });

  test('healthz URL uses https on the same host', () {
    expect(
      HermesWsUrl.healthzUri('wss://nuc-1.tail04f2b7.ts.net/ws').toString(),
      'https://nuc-1.tail04f2b7.ts.net/healthz',
    );
  });

  test('Bearer header is set when a token is present', () {
    expect(HermesWsUrl.headers('abc'), {'Authorization': 'Bearer abc'});
    expect(HermesWsUrl.headers(''), isEmpty);
  });

  test('detects HTTP 401 handshake failures', () {
    expect(
      HermesWsUrl.looksUnauthorized(
        Exception('HTTP status code: 401 unauthorized'),
      ),
      isTrue,
    );
    expect(
      HermesWsUrl.looksUnauthorized(Exception('connection refused')),
      isFalse,
    );
  });
}
