import 'package:flutter_test/flutter_test.dart';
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
        () => validateStudioTranscript(
          transcript()..addAll(invalid),
          'ta-LK',
        ),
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
