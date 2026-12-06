import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../config/app_config.dart';
import '../auth/auth_session.dart';
import '../auth/browser_session_sync.dart';
import 'backend_connection.dart';
import 'retry_after.dart';

part 'api_transport.dart';
part 'api_session.dart';
part 'api_browser_credentials.dart';
part 'api_files.dart';

typedef BrowserCredentials =
    ({String userId, String token, DateTime expiresAt, String csrf});

class ApiException implements Exception {
  const ApiException(this.statusCode, this.message, {this.retryAfter});

  final int statusCode;
  final String message;
  final Duration? retryAfter;

  @override
  String toString() => message;
}

class ApiClient extends _ApiTransport with _ApiSession, _ApiFiles {
  ApiClient(super.httpClient, {super.requestTimeout, super.browserSessions});

  static BrowserCredentials parseBrowserSession(Object? data) =>
      _parseBrowserCredentials(data);

  // GET request.
  Future<dynamic> get(String path, {String? idempotencyKey}) async {
    final response = await _sendAuthenticated(
      path,
      (accessToken) => _http.get(
        _uri(path),
        headers: {
          ..._headersFor(accessToken),
          if (idempotencyKey != null) 'Idempotency-Key': idempotencyKey,
        },
      ),
    );

    return _parse(response);
  }

  // POST request with optional idempotency key.
  Future<dynamic> post(
    String path,
    Map<String, dynamic> data, {
    String? key,
  }) async {
    final body = jsonEncode(data);

    final response = await _sendAuthenticated(
      path,
      (accessToken) => _http.post(
        _uri(path),
        headers: {
          ..._headersFor(accessToken),
          if (key != null) 'Idempotency-Key': key,
        },
        body: body,
      ),
    );

    return _parse(response);
  }

  /// Stitch operations can legitimately run longer than ordinary API calls.
  /// No retry on timeout: generation may already have incurred provider usage.
  Future<dynamic> postProvider(String path, Map<String, dynamic> data) async {
    final body = jsonEncode(data);
    final response = await _sendAuthenticated(
      path,
      (token) =>
          _http.post(_uri(path), headers: _headersFor(token), body: body),
      timeout: const Duration(seconds: 610),
    );
    return _parse(response);
  }

  Future<dynamic> patch(String path, Map<String, dynamic> data) async {
    final body = jsonEncode(data);
    final response = await _sendAuthenticated(
      path,
      (token) =>
          _http.patch(_uri(path), headers: _headersFor(token), body: body),
    );
    return _parse(response);
  }

  // PUT request.
  Future<dynamic> put(String path, Map<String, dynamic> data) async {
    final body = jsonEncode(data);

    final response = await _sendAuthenticated(
      path,
      (accessToken) =>
          _http.put(_uri(path), headers: _headersFor(accessToken), body: body),
    );

    return _parse(response);
  }

  // DELETE request.
  Future<void> delete(String path) async {
    final response = await _sendAuthenticated(
      path,
      (accessToken) =>
          _http.delete(_uri(path), headers: _headersFor(accessToken)),
    );

    _parse(response);
  }

  // Registration email verification.
  Future<void> requestRegistrationVerification(String accessToken) async {
    if (accessToken.trim().isEmpty) {
      throw const ApiException(401, 'Missing registration credential.');
    }

    final generation = authSession.generation;

    final response = await _network(
      () => _http.post(
        _uri('/api/account-security/email-verification/request'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $accessToken',
        },
        body: jsonEncode(<String, dynamic>{}),
      ),
    );

    _ensureSession(generation);

    _parse(response);

    if (response.statusCode != 202 && response.statusCode != 204) {
      throw const ApiException(502, 'Unexpected email verification response.');
    }
  }

  void dispose() => _http.close();
}
