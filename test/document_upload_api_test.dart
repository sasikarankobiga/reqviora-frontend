import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';
import 'package:reqviora_frontend/features/voice_processing/data/datasources/recorded_audio.dart';

void main() {
  const projectId = 'd5859ac2-7a39-4f5a-b937-5f1b2b591111';

  final cases = <String, String>{
    'requirements.pdf': 'application/pdf',
    'requirements.docx':
        'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'requirements.txt': 'text/plain',
  };

  for (final entry in cases.entries) {
    test('Upload ${entry.key} uses correct multipart contract', () async {
      var calls = 0;

      final client = MockClient((request) async {
        calls++;

        expect(request.method, 'POST');
        expect(request.url.path, '/api/projects/$projectId/documents');

        final contentType = request.headers['content-type'] ?? '';
        expect(contentType, contains('multipart/form-data'));

        final body = latin1.decode(request.bodyBytes);

        expect(body, contains('name="file"'));
        expect(body, contains('filename="${entry.key}"'));
        expect(body, contains(entry.value));

        expect(body, isNot(contains('name="expectedVersion"')));

        return http.Response(
          jsonEncode({
            'id': 'document-id',
            'projectId': projectId,
            'fileName': entry.key,
            'mediaType': entry.value,
            'sizeBytes': 3,
            'createdAt': '2026-11-23T10:00:00Z',
          }),
          200,
          headers: {'content-type': 'application/json'},
        );
      });

      final api = ApiClient(client);

      final result = await api.uploadSource(
        projectId,
        0,
        entry.key,
        Uint8List.fromList([65, 66, 67]),
      );

      expect(result['fileName'], entry.key);
      expect(calls, 1);

      client.close();
    });
  }

  test('OCR rejects invalid segments and keeps valid sequence order', () async {
    const documentId = '11111111-1111-4111-8111-111111111111';
    var segments = <Map<String, dynamic>>[
      {'sequence': 1, 'text': 'Second'},
      {'sequence': 0, 'text': 'First'},
    ];
    final api = ApiClient(MockClient((request) async {
      expect(request.url.path,
          '/api/projects/$projectId/documents/$documentId/ocr');
      return http.Response(jsonEncode({
        'uploadedFileId': documentId,
        'segments': segments,
      }), 200);
    }));
    addTearDown(api.dispose);
    final repo = StudioInputRepository(api);
    expect(await repo.parseDocument(projectId, documentId, useOcr: true),
        'First\n\nSecond');
    for (final invalid in [
      {'sequence': -1, 'text': 'Invalid'},
      {'sequence': 0, 'text': '   '},
    ]) {
      segments = [invalid];
      await expectLater(
        repo.parseDocument(projectId, documentId, useOcr: true),
        throwsFormatException,
      );
    }
  });

  test('Voice requires a valid nonempty transcript identifier', () async {
    var id = '11111111-1111-4111-8111-111111111111';
    final api = ApiClient(MockClient((request) async {
      expect(request.url.path,
          '/api/projects/$projectId/input-intelligence/voice/transcribe');
      return http.Response(jsonEncode({
        'transcriptId': id,
        'audioFileId': '22222222-2222-4222-8222-222222222222',
        'languageCode': 'ta',
        'originalText': 'வணக்கம்',
        'editableText': 'வணக்கம்',
        'revision': 1,
        'segments': [
          {'startMs': 0, 'endMs': 1000, 'text': 'வணக்கம்'},
        ],
      }), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    }));
    addTearDown(api.dispose);
    final repo = StudioInputRepository(api);
    final audio = RecordedAudio(
      bytes: Uint8List.fromList([1, 2, 3]),
      durationSeconds: 1,
    );
    expect(await repo.transcribe(projectId, audio, 'ta'), 'வணக்கம்');
    for (final invalid in ['', 'bad-id', '00000000-0000-0000-0000-000000000000']) {
      id = invalid;
      await expectLater(
        repo.transcribe(projectId, audio, 'ta'),
        throwsFormatException,
      );
    }
  });

  test('Unsupported file extension is rejected', () async {
    var calls = 0;

    final client = MockClient((request) async {
      calls++;
      return http.Response('Unexpected request', 500);
    });

    final api = ApiClient(client);

    await expectLater(
      api.uploadSource(
        projectId,
        0,
        'script.exe',
        Uint8List.fromList([1, 2, 3]),
      ),
      throwsArgumentError,
    );

    expect(calls, 0);

    client.close();
  });
}
