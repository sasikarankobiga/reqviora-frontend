part of 'api_client.dart';

mixin _ApiFiles on _ApiTransport, _ApiSession {
  Future<Map<String, dynamic>> uploadProfileImage(
    String filename,
    Uint8List bytes,
  ) async {
    if (bytes.isEmpty || bytes.length > 2 * 1024 * 1024) {
      throw ArgumentError('Choose an image no larger than 2 MB.');
    }
    final mediaType = switch (filename.split('.').last.toLowerCase()) {
      'png' => MediaType('image', 'png'),
      'jpg' || 'jpeg' => MediaType('image', 'jpeg'),
      'webp' => MediaType('image', 'webp'),
      _ => throw ArgumentError('Choose a PNG, JPEG or WebP image.'),
    };
    const path = '/api/users/me/profile-image';
    final response = await _sendAuthenticated(path, (token) async {
      final request = http.MultipartRequest('POST', _uri(path));
      request.headers.addAll(_multipartHeadersFor(token));
      request.files.add(
        http.MultipartFile.fromBytes(
          'file',
          bytes,
          filename:
              'avatar.${mediaType.subtype == 'jpeg' ? 'jpg' : mediaType.subtype}',
          contentType: mediaType,
        ),
      );
      return http.Response.fromStream(await _http.send(request));
    });
    final result = _parse(response);
    if (result is! Map<String, dynamic>) {
      throw const ApiException(502, 'Invalid profile image response.');
    }
    return result;
  }

  // Document source upload.
  Future<Map<String, dynamic>> uploadSource(
    String projectId,
    int expectedVersion,
    String name,
    Uint8List data,
  ) async {
    if (expectedVersion < 0) {
      throw ArgumentError.value(
        expectedVersion,
        'expectedVersion',
        'Cannot be negative',
      );
    }

    final extension = name.split('.').last.toLowerCase();

    final mediaType = switch (extension) {
      'pdf' => MediaType('application', 'pdf'),
      'docx' => MediaType(
        'application',
        'vnd.openxmlformats-officedocument.wordprocessingml.document',
      ),
      'txt' => MediaType('text', 'plain'),
      _ =>
        throw ArgumentError.value(
          name,
          'name',
          'Only PDF, DOCX and TXT files are supported',
        ),
    };

    final path = '/api/projects/$projectId/documents';

    var snapshot = _snapshot();

    final generation = snapshot.generation;

    final expires = authSession.accessExpiresAt;

    if (expires != null &&
        expires.isBefore(
          DateTime.now().toUtc().add(const Duration(seconds: 30)),
        ) &&
        _canRefresh(path, snapshot)) {
      await _refreshOnce(snapshot);

      _ensureSession(generation);

      snapshot = _snapshot();
    }

    _ensureSession(generation);

    final request = http.MultipartRequest('POST', _uri(path));

    request.headers.addAll(_multipartHeadersFor(snapshot.accessToken));

    request.files.add(
      http.MultipartFile.fromBytes(
        'file',
        data,
        filename: name,
        contentType: mediaType,
      ),
    );

    final received = await _network(() async {
      final response = await _http.send(request);

      return http.Response.fromStream(response);
    });

    _ensureSession(generation);

    final result = _parse(received);

    if (result is! Map) {
      throw ApiException(
        received.statusCode,
        'Invalid document upload response.',
      );
    }

    return Map<String, dynamic>.from(result);
  }

  // Binary file and ZIP download.
  Future<List<int>> getBytes(String path) async {
    final response = await _sendAuthenticated(
      path,
      (accessToken) => _http.get(_uri(path), headers: _headersFor(accessToken)),
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      _parse(response);

      throw ApiException(response.statusCode, 'Download failed');
    }

    return response.bodyBytes;
  }

  // Voice transcription.
  Future<Map<String, dynamic>> transcribeAudio({
    required String projectId,
    required String filename,
    required Uint8List bytes,
    required String languageCode,
    required int durationSeconds,
    required bool consentGranted,
  }) async {
    if (!consentGranted) {
      throw ArgumentError('Voice processing consent is required');
    }

    if (!['en', 'ta', 'en-LK', 'ta-LK'].contains(languageCode)) {
      throw ArgumentError('Unsupported language');
    }

    if (bytes.isEmpty || bytes.length > 25000000) {
      throw ArgumentError('Audio must be between 1 byte and 25 MB');
    }

    if (durationSeconds < 1 || durationSeconds > 1800) {
      throw ArgumentError('Audio duration must be 1 to 1800 seconds');
    }

    final mediaType = switch (filename.split('.').last.toLowerCase()) {
      'wav' => MediaType('audio', 'wav'),
      'mp3' => MediaType('audio', 'mpeg'),
      'm4a' || 'mp4' => MediaType('audio', 'mp4'),
      'webm' => MediaType('audio', 'webm'),
      _ => throw ArgumentError('Unsupported audio format'),
    };

    final path = '/api/projects/$projectId/input-intelligence/voice/transcribe';

    Future<http.Response> send(String? accessToken) async {
      final request = http.MultipartRequest('POST', _uri(path));

      request.headers.addAll(_multipartHeadersFor(accessToken));

      request.fields.addAll({
        'LanguageCode': languageCode,
        'DurationSeconds': durationSeconds.toString(),
        'ConsentGranted': consentGranted.toString(),
      });

      request.files.add(
        http.MultipartFile.fromBytes(
          'Audio',
          bytes,
          filename: filename,
          contentType: mediaType,
        ),
      );

      final response = await _http.send(request);

      return http.Response.fromStream(response);
    }

    final response = await _sendAuthenticated(path, send);

    final result = _parse(response);

    if (result is! Map) {
      throw const FormatException('Invalid transcript response');
    }

    return Map<String, dynamic>.from(result);
  }
}
