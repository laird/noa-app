import 'package:flutter_test/flutter_test.dart';
import 'package:noa/features/local_hermes/services/hermes_health_check.dart';

void main() {
  test('reports success when /healthz returns ok', () async {
    final result = await checkHermesHealth(
      'wss://nuc-1.tail04f2b7.ts.net/ws',
      getter: (uri) async {
        expect(uri.toString(), 'https://nuc-1.tail04f2b7.ts.net/healthz');
        return const HermesHealthResult(
          ok: true,
          statusCode: 200,
          message: 'Bridge is healthy',
        );
      },
    );
    expect(result.ok, isTrue);
  });

  test('reports failure when the getter throws', () async {
    final result = await checkHermesHealth(
      'wss://nuc-1.tail04f2b7.ts.net/ws',
      getter: (uri) async => throw Exception('offline'),
    );
    expect(result.ok, isFalse);
    expect(result.message, contains('Could not reach'));
  });
}
