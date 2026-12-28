import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:logging/logging.dart';
import 'package:noa/features/local_hermes/constants/local_hermes_constants.dart';
import 'package:noa/features/local_hermes/services/hermes_ws_url.dart';

final _log = Logger('HermesHealthCheck');

class HermesHealthResult {
  const HermesHealthResult({
    required this.ok,
    required this.message,
    this.statusCode,
  });

  final bool ok;
  final String message;
  final int? statusCode;
}

typedef HermesHealthGetter = Future<HermesHealthResult> Function(
  Uri healthzUri,
);

/// `GET /healthz` on the same host as the WebSocket URL. No token required.
Future<HermesHealthResult> checkHermesHealth(
  String wsUrl, {
  HermesHealthGetter? getter,
  Duration timeout = LocalHermesConstants.healthTimeout,
}) async {
  final uri = HermesWsUrl.healthzUri(wsUrl);
  final fetch = getter ?? _httpGet;
  try {
    return await fetch(uri).timeout(timeout);
  } on TimeoutException {
    return HermesHealthResult(
      ok: false,
      message: 'Health check timed out for ${HermesWsUrl.describe(uri)}',
    );
  } catch (error) {
    _log.warning('Hermes health check failed ${HermesWsUrl.describe(uri)}');
    return HermesHealthResult(
      ok: false,
      message: 'Could not reach ${HermesWsUrl.describe(uri)}',
    );
  }
}

Future<HermesHealthResult> _httpGet(Uri uri) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(uri);
    final response = await request.close();
    final body = await utf8.decodeStream(response);
    final trimmed = body.trim();
    final ok = response.statusCode == 200 && trimmed.toLowerCase() == 'ok';
    return HermesHealthResult(
      ok: ok,
      statusCode: response.statusCode,
      message: ok
          ? 'Bridge is healthy (${HermesWsUrl.describe(uri)})'
          : 'Health check returned HTTP ${response.statusCode}',
    );
  } finally {
    client.close(force: true);
  }
}
