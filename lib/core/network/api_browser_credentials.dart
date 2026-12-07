part of 'api_client.dart';

String _readBrowserCsrf(Object? data) {
  final csrf = data is Map ? data['csrfToken'] : null;
  if (csrf is! String || !RegExp(r'^[0-9a-f]{64}$').hasMatch(csrf)) {
    throw const ApiException(502, 'Invalid browser session response.');
  }
  return csrf;
}

BrowserCredentials _parseBrowserCredentials(Object? data) {
  final csrf = _readBrowserCsrf(data);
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

void _ensureBrowserRefreshCooldown(
  ({int generation, DateTime until})? cooldown,
  int generation,
) {
  final now = DateTime.now();
  if (cooldown != null &&
      cooldown.generation == generation &&
      cooldown.until.isAfter(now)) {
    throw ApiException(
      429,
      'Session refresh is rate limited. Try again shortly.',
      retryAfter: cooldown.until.difference(now),
    );
  }
}
