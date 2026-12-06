part of 'api_client.dart';

mixin _ApiSession on _ApiTransport {
  Future<bool>? _refreshInFlight;
  int? _refreshGeneration;
  int? _browserLogoutGeneration;
  ({int generation, DateTime until})? _browserRefreshCooldown;

  bool _canRefresh(String path, _SessionSnapshot snapshot) =>
      !path.startsWith('/api/auth/') &&
      authSession.generation == snapshot.generation &&
      authSession.authenticated &&
      _browserLogoutGeneration != snapshot.generation &&
      (browserSessions
          ? authSession.csrfToken != null
          : snapshot.refreshToken != null);

  Future<bool> _recoverUnauthorized(
    String path,
    _SessionSnapshot snapshot,
  ) async {
    _ensureSession(snapshot.generation);

    if (!_canRefresh(path, snapshot)) {
      return false;
    }

    if (authSession.token != snapshot.accessToken) {
      return authSession.authenticated;
    }

    if (authSession.refreshToken != snapshot.refreshToken) {
      return false;
    }

    final refreshed = await _refreshOnce(snapshot);

    _ensureSession(snapshot.generation);

    return refreshed;
  }

  Future<bool> _refreshOnce(_SessionSnapshot snapshot) async {
    if (authSession.generation != snapshot.generation ||
        !authSession.authenticated ||
        (!browserSessions && snapshot.refreshToken == null)) {
      return false;
    }

    if (authSession.refreshToken != snapshot.refreshToken) {
      return authSession.token != snapshot.accessToken;
    }

    final pending = _refreshInFlight;

    if (pending != null && _refreshGeneration == snapshot.generation) {
      return pending;
    }

    final result = _exchangeRefresh(snapshot);

    _refreshInFlight = result;
    _refreshGeneration = snapshot.generation;

    try {
      return await result;
    } finally {
      if (identical(_refreshInFlight, result)) {
        _refreshInFlight = null;
        _refreshGeneration = null;
      }
    }
  }

  Future<bool> _exchangeRefresh(_SessionSnapshot snapshot) async {
    if (browserSessions) {
      final cooldown = _browserRefreshCooldown;
      final now = DateTime.now();
      if (cooldown != null &&
          cooldown.generation == snapshot.generation &&
          cooldown.until.isAfter(now)) {
        throw ApiException(
          429,
          'Session refresh is rate limited. Try again shortly.',
          retryAfter: cooldown.until.difference(now),
        );
      }
      try {
        final result = await withBrowserCookieLock(() async {
          _ensureSession(snapshot.generation);
          final csrf =
              sharedBrowserCookieJar
                  ? await _browserCsrf(snapshot.generation)
                  : authSession.csrfToken;
          if (csrf == null) throw const ApiException(401, 'Session expired.');
          return _browserRefresh(snapshot.generation, csrf);
        });
        if (authSession.generation != snapshot.generation) return false;
        if (result.userId != authSession.browserUserId) {
          authSession.signOut(expired: true);
          return false;
        }
        return authSession.refreshBrowserSession(
          snapshot.generation,
          result.token,
          result.expiresAt,
          result.csrf,
        );
      } on ApiException catch (error) {
        _ensureSession(snapshot.generation);
        if (authSession.generation == snapshot.generation &&
            (error.statusCode == 401 || error.statusCode == 403)) {
          authSession.signOut(expired: true);
        }
        if (error.statusCode == 429) {
          _browserRefreshCooldown = (
            generation: snapshot.generation,
            until: DateTime.now().add(
              error.retryAfter ?? const Duration(seconds: 5),
            ),
          );
        }
        if (error.statusCode == 429 ||
            error.statusCode == 0 ||
            error.statusCode >= 500) {
          rethrow;
        }
        return false;
      }
    }
    final currentToken = snapshot.refreshToken;

    if (currentToken == null) {
      return false;
    }

    try {
      final response = await _network(
        () => _http.post(
          _uri('/api/auth/refresh'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'refreshToken': currentToken}),
        ),
      );

      if (authSession.generation != snapshot.generation) {
        return false;
      }

      if (authSession.refreshToken != currentToken) {
        return authSession.authenticated &&
            authSession.token != snapshot.accessToken;
      }

      if (response.statusCode == 401 || response.statusCode == 403) {
        authSession.signOut(expired: true);
        return false;
      }

      if (response.statusCode < 200 || response.statusCode >= 300) {
        return false;
      }

      final data = jsonDecode(response.body);

      if (data is! Map) {
        return false;
      }

      final access = data['accessToken'];
      final refresh = data['refreshToken'];
      final expiresValue = data['accessTokenExpiresAt'];

      if (access is! String ||
          refresh is! String ||
          expiresValue is! String ||
          access.trim().isEmpty ||
          refresh.trim().isEmpty) {
        return false;
      }

      final expires = DateTime.tryParse(expiresValue);

      if (expires == null || !expires.isAfter(DateTime.now().toUtc())) {
        return false;
      }

      return authSession.replaceRefreshedSession(
        expectedGeneration: snapshot.generation,
        expectedRefreshToken: currentToken,
        accessToken: access,
        refreshToken: refresh,
        accessExpiresAt: expires,
      );
    } on Exception {
      // Temporary network errors do not discard
      // a potentially valid authentication session.
      return false;
    }
  }

  Future<void> restoreBrowserSession() async {
    if (!browserSessions || authSession.authenticated) return;
    final generation = authSession.generation;
    try {
      final result = await withBrowserCookieLock(() async {
        final csrf = await _browserCsrf(generation);
        return _browserRefresh(generation, csrf);
      });
      if (authSession.generation == generation) {
        authSession.startBrowserSession(
          result.userId,
          result.token,
          result.expiresAt,
          result.csrf,
        );
      }
    } on ApiException {
      // An absent cookie or unavailable service leaves the app signed out.
    }
  }

  Future<void> logoutBrowserSession(int generation) async {
    _browserLogoutGeneration = generation;
    await _refreshInFlight;
    _ensureSession(generation);
 feature/thikal-v4-frontend-development
    final csrf = authSession.csrfToken;
    if (csrf == null) return;
    final response = await _network(
      () => _http.post(
        _uri('/api/auth/browser/logout'),
        headers: {'X-CSRF-Token': csrf},
      ),
    );
    _ensureSession(generation);
    _parse(response);
    authSession.confirmBrowserLogout(generation);

    await withBrowserCookieLock(() async {
      _ensureSession(generation);
      final csrf =
          sharedBrowserCookieJar
              ? await _browserCsrf(generation)
              : authSession.csrfToken;
      if (csrf == null) return;
      final response = await _network(
        () => _http.post(
          _uri('/api/auth/browser/logout'),
          headers: {'X-CSRF-Token': csrf},
        ),
      );
      _ensureSession(generation);
      _parse(response);
      notifyBrowserSession(signedIn: false);
    });
 develop
  }

  Future<BrowserCredentials> _browserRefresh(
    int generation,
    String csrf,
  ) async {
    _ensureSession(generation);
    final response = await _network(
      () => _http.post(
        _uri('/api/auth/browser/refresh'),
        headers: {'Accept': 'application/json', 'X-CSRF-Token': csrf},
      ),
    );
    _ensureSession(generation);
    return parseBrowserSession(_parse(response));
  }

  Future<String> _browserCsrf(int generation) async {
    _ensureSession(generation);
    final response = await _network(
      () => _http.get(
        _uri('/api/auth/browser/csrf'),
        headers: {'Accept': 'application/json'},
      ),
    );
    _ensureSession(generation);
    return _readCsrf(_parse(response));
  }

  static String _readCsrf(Object? data) {
    final csrf = data is Map ? data['csrfToken'] : null;
    if (csrf is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(csrf)) {
      throw const ApiException(502, 'Invalid browser session response.');
    }
    return csrf;
  }

  static BrowserCredentials parseBrowserSession(Object? data) {
    final csrf = _readCsrf(data);
    final response = data as Map;
    final token = response['accessToken'];
    final userId = response['userId'];
    final rawExpiry = response['accessTokenExpiresAt'];
    final expiry = rawExpiry is String ? DateTime.tryParse(rawExpiry) : null;
    if (userId is! String ||
        !RegExp(
          r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
        ).hasMatch(userId) ||
        token is! String ||
        token.trim().isEmpty ||
        expiry == null ||
        !expiry.isAfter(DateTime.now().toUtc())) {
      throw const ApiException(502, 'Invalid browser session credentials.');
    }
    return (userId: userId, token: token, expiresAt: expiry, csrf: csrf);
  }

  Future<http.Response> _sendAuthenticated(
    String path,
    Future<http.Response> Function(String? accessToken) send, {
    Duration? timeout,
  }) async {
    final snapshot = _snapshot();

    _ensureSession(snapshot.generation);

    var response = await _network(
      () => send(snapshot.accessToken),
      timeout: timeout,
    );

    _ensureSession(snapshot.generation);

    if (response.statusCode == 401 &&
        await _recoverUnauthorized(path, snapshot)) {
      _ensureSession(snapshot.generation);

      response = await _network(
        () => send(authSession.token),
        timeout: timeout,
      );
    }

    _ensureSession(snapshot.generation);

    return response;
  }
}
