import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/voice_processing/data/datasources/recorded_audio.dart';

void main() {
  test('Microphone recording retains existing filename', () {
    final audio = RecordedAudio(
      bytes: Uint8List.fromList([1, 2, 3]),
      durationSeconds: 10,
    );

    expect(audio.name, 'microphone-recording.webm');
    expect(audio.durationSeconds, 10);
  });

  for (final filename in [
    'requirements.wav',
    'requirements.mp3',
    'requirements.m4a',
    'requirements.mp4',
    'requirements.webm',
  ]) {
    test('Uploaded audio preserves filename: $filename', () {
      final bytes = Uint8List.fromList([1, 2, 3]);

      final audio = RecordedAudio(
        bytes: bytes,
        durationSeconds: 45,
        filename: filename,
      );

      expect(audio.name, filename);
      expect(audio.bytes, bytes);
      expect(audio.durationSeconds, 45);
    });
  }

  test('Empty audio is rejected', () {
    expect(
      () => RecordedAudio(bytes: Uint8List(0), durationSeconds: 10),
      throwsArgumentError,
    );
  });

  test('Oversized audio is rejected', () {
    expect(
      () => RecordedAudio(bytes: Uint8List(25000001), durationSeconds: 10),
      throwsArgumentError,
    );
  });

  for (final seconds in [0, -1, 1801]) {
    test('Invalid duration is rejected: $seconds', () {
      expect(
        () => RecordedAudio(
          bytes: Uint8List.fromList([1]),
          durationSeconds: seconds,
        ),
        throwsArgumentError,
      );
    });
  }

  for (final seconds in [1, 1800]) {
    test('Valid duration boundary: $seconds', () {
      final audio = RecordedAudio(
        bytes: Uint8List.fromList([1]),
        durationSeconds: seconds,
      );

      expect(audio.durationSeconds, seconds);
    });
  }
}
