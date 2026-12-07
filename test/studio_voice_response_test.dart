import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';

Map<String, dynamic> transcript() => {
  'transcriptId': '11111111-1111-4111-8111-111111111111',
  'audioFileId': '22222222-2222-4222-8222-222222222222',
  'languageCode': 'ta-LK',
  'revision': 1,
  'originalText': 'Original transcript',
  'editableText': 'Editable transcript',
  'segments': [
    {'startMs': 0, 'endMs': 100, 'text': 'First'},
    {'startMs': 100, 'endMs': 200, 'text': 'Second'},
  ],
};

void main() {
  test('Confirmation resumes after the server saved the edit', () async {
    const id = '11111111-1111-4111-8111-111111111111';
    const project = 'project';
    const edited = 'Reviewed text';
    final calls = <String>[];
    var revision = 1;
    var text = 'Original transcript';
    var status = 'draft';
    var failReview = true;
    final api = ApiClient(
      MockClient((request) async {
        calls.add(request.method);
        expect(
          request.url.path,
          startsWith(
            '/api/projects/$project/input-intelligence/voice/transcripts/$id',
          ),
        );
        if (request.method == 'PUT') {
          final body = jsonDecode(request.body) as Map;
          expect(body['expectedRevision'], 1);
          text = body['editedText'] as String;
          revision++;
        } else if (request.method == 'POST') {
          final body = jsonDecode(request.body) as Map;
          expect(body, {'expectedRevision': 2, 'acknowledgedByUser': true});
          if (failReview) return http.Response('{}', 503);
          status = 'reviewed';
          revision++;
        }
        return http.Response(
          jsonEncode({
            'transcriptId': id,
            'status': status,
            'editableText': text,
            'revision': revision,
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      }),
      browserSessions: false,
    );
    addTearDown(api.dispose);
    final repo = StudioInputRepository(api);
    await expectLater(
      repo.confirmTranscript(project, id, edited),
      throwsA(isA<ApiException>()),
    );
    failReview = false;
    await repo.confirmTranscript(project, id, edited);
    await repo.confirmTranscript(project, id, edited);
    await expectLater(
      repo.confirmTranscript(project, id, 'Concurrent change'),
      throwsA(
        isA<ApiException>().having((error) => error.statusCode, 'status', 409),
      ),
    );
    expect(calls, ['GET', 'PUT', 'POST', 'GET', 'POST', 'GET', 'GET']);
  });

  test('Accepts a valid transcript with ordered segments', () {
    expect(
      validateStudioTranscript(transcript(), 'ta-LK'),
      'Editable transcript',
    );
  });

  test('Rejects invalid identity, language and revision', () {
    for (final invalid in [
      {'audioFileId': '00000000-0000-0000-0000-000000000000'},
      {'languageCode': 'en'},
      {'revision': 2},
      {'originalText': ''},
    ]) {
      expect(
        () => validateStudioTranscript(transcript()..addAll(invalid), 'ta-LK'),
        throwsFormatException,
      );
    }
  });

  test('Rejects empty, negative and overlapping segments', () {
    for (final segments in [
      [],
      [
        {'startMs': -1, 'endMs': 100, 'text': 'First'},
      ],
      [
        {'startMs': 0, 'endMs': 100, 'text': 'First'},
        {'startMs': 99, 'endMs': 200, 'text': 'Second'},
      ],
      [
        {'startMs': 0, 'endMs': 0, 'text': 'First'},
      ],
    ]) {
      expect(
        () => validateStudioTranscript(
          transcript()..['segments'] = segments,
          'ta-LK',
        ),
        throwsFormatException,
      );
    }
  });
}
