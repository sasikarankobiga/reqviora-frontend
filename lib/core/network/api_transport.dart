part of 'api_client.dart';

class _SessionSnapshot {
  const _SessionSnapshot({
    required this.generation,
    required this.accessToken,
    required this.refreshToken,
  });

  final int generation;
  final String? accessToken;
  final String? refreshToken;
}

abstract class _ApiTransport {
  _ApiTransport(
    http.Client httpClient, {
    this.requestTimeout = const Duration(seconds: 60),
    this.browserSessions = kIsWeb && !isLocalDemo,
  }) : _http = httpClient;

  final http.Client _http;
  final Duration requestTimeout;
  final bool browserSessions;

  Future<T> _network<T>(Future<T> Function() send, {Duration? timeout}) async {
    backendConnection.setPhase(
      backendConnection.phase == BackendConnectionPhase.active
          ? BackendConnectionPhase.reconnecting
          : BackendConnectionPhase.connecting,
    );
    try {
      final result = await send().timeout(timeout ?? requestTimeout);
      backendConnection.setPhase(BackendConnectionPhase.active);
      return result;
    } on TimeoutException {
      backendConnection.setPhase(BackendConnectionPhase.unavailable);
      throw const ApiException(
        0,
        'The request timed out. Check the current status before retrying.',
      );
    } on http.ClientException {
      backendConnection.setPhase(BackendConnectionPhase.unavailable);
      throw const ApiException(
        0,
        'Cannot connect to backend. Please check your connection.',
      );
    }
  }

  Uri _uri(String path) {
    final base = Uri.tryParse(apiBaseUrl);
    final target = Uri.tryParse(path);

    if (base == null ||
        !['http', 'https'].contains(base.scheme) ||
        base.host.isEmpty ||
        base.userInfo.isNotEmpty ||
        base.hasFragment ||
        base.hasQuery) {
      throw const ApiException(0, 'Invalid backend configuration.');
    }

    if (target == null ||
        target.hasScheme ||
        target.hasAuthority ||
        target.hasFragment ||
        !path.startsWith('/api/') ||
        path.contains('\\') ||
        !target.path.startsWith('/api/')) {
      throw const ApiException(0, 'Invalid API request path.');
    }

    if (kReleaseMode && (isLocalDemo || base.scheme != 'https')) {
      throw const ApiException(
        0,
        'Production mode requires HTTPS and real authentication.',
      );
    }

    return base.resolve(path);
  }

  _SessionSnapshot _snapshot() => _SessionSnapshot(
    generation: authSession.generation,
    accessToken: authSession.token,
    refreshToken: authSession.refreshToken,
  );

  Map<String, String> _headersFor(String? accessToken) => {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    if (isLocalDemo && !kReleaseMode) 'X-Reqviora-Local-Demo': 'true',
  };

  Map<String, String> _multipartHeadersFor(String? accessToken) => {
    'Accept': 'application/json',
    if (accessToken != null) 'Authorization': 'Bearer $accessToken',
    if (isLocalDemo && !kReleaseMode) 'X-Reqviora-Local-Demo': 'true',
  };

  void _ensureSession(int generation) {
    if (authSession.generation != generation) {
      throw const ApiException(
        401,
        'The authentication session changed. Please retry.',
      );
    }
  }

  dynamic _parse(http.Response response) {
    dynamic data;

    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } on FormatException {
      if (response.statusCode >= 200 && response.statusCode < 300) {
        throw ApiException(response.statusCode, 'Invalid response from server');
      }

      data = null;
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message =
          data is Map
              ? (data['code'] ?? data['title'] ?? 'Request failed')
              : 'Request failed';

      throw ApiException(
        response.statusCode,
        '$message (HTTP ${response.statusCode})',
        retryAfter:
            response.statusCode == 429 || response.statusCode == 503
                ? parseRetryAfter(
                  response.headers.entries
                      .where(
                        (header) => header.key.toLowerCase() == 'retry-after',
                      )
                      .firstOrNull
                      ?.value,
                  now: DateTime.now(),
                )
                : null,
      );
    }

    return data;
  }
}
