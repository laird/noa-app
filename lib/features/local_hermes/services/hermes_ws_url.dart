/// Builds Hermes bridge URLs without putting the token in logs.
abstract final class HermesWsUrl {
  HermesWsUrl._();

  /// Adds `?token=` when [token] is non-empty. Existing query keys are kept.
  static Uri connectUri(String wsUrl, {String? token}) {
    final uri = Uri.parse(wsUrl.trim());
    if (token == null || token.isEmpty) {
      return uri;
    }
    final params = Map<String, String>.from(uri.queryParameters);
    params['token'] = token;
    return uri.replace(queryParameters: params);
  }

  /// `Authorization: Bearer` header for mobile IO sockets.
  static Map<String, String> headers(String? token) {
    if (token == null || token.isEmpty) {
      return const {};
    }
    return {'Authorization': 'Bearer $token'};
  }

  /// `wss://host/ws` → `https://host/healthz`.
  static Uri healthzUri(String wsUrl) {
    final uri = Uri.parse(wsUrl.trim());
    final scheme = switch (uri.scheme) {
      'wss' => 'https',
      'ws' => 'http',
      'https' => 'https',
      'http' => 'http',
      _ => 'https',
    };
    return Uri(
      scheme: scheme,
      host: uri.host,
      port: uri.hasPort ? uri.port : null,
      path: '/healthz',
    );
  }

  /// Host and path only — never the token query.
  static String describe(Uri uri) {
    final port = uri.hasPort ? ':${uri.port}' : '';
    return '${uri.scheme}://${uri.host}$port${uri.path}';
  }

  static bool looksUnauthorized(Object error) {
    final text = error.toString().toLowerCase();
    return text.contains('401') ||
        text.contains('unauthorized') ||
        text.contains('status code: 401');
  }
}
