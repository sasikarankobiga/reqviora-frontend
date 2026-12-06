import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';

import 'browser_admin_mfa_checks.dart' show AdminFixtureInteract;
import 'browser_source_checks.dart';

Future<void> exerciseVoiceReview(
  WidgetTester tester,
  ApiClient api,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap,
) async {
  final project =
      await api.post('/api/projects', {
            'name': 'Voice review fixture',
            'description': 'Isolated voice verification project',
          })
          as Map;
  final id = project['id'] as String;
  final projectPath = '/api/projects/$id';
  final intake = '/projects/$id/studio/input';
  appRouter.go(intake);
  final voiceMode = find.widgetWithText(ChoiceChip, 'Voice');
  await tap(tester, voiceMode);

  final record = find.text('Record audio');
  final pause = find.text('Pause');
  final resume = find.text('Resume');
  final stop = find.text('Stop recording');
  await tap(tester, record);
  await wait(tester, pause);
  await tap(tester, pause);
  await wait(tester, resume);
  await tap(tester, resume);
  await wait(tester, pause);
  await tap(tester, find.text('Cancel recording'));
  await wait(tester, find.text('Recording cancelled.'));
  expect(find.text('Play recording'), findsNothing);

  await tap(tester, record);
  await wait(tester, stop);
  // Let the actual browser recorder receive input from Chrome's synthetic mic.
  await Future<void>.delayed(const Duration(milliseconds: 1400));
  await tap(tester, stop);
  await wait(tester, find.text('Recording ready for review.'));
  await tap(tester, find.text('Play recording'));
  await wait(
    tester,
    find.byWidgetPredicate(
      (widget) =>
          widget is OutlinedButton &&
          widget.key == const ValueKey('studio-upload-audio') &&
          widget.onPressed != null,
    ),
  );
  expect(find.text('Unable to play this audio file.'), findsNothing);

  final upload = find.byKey(const ValueKey('studio-upload-audio'));
  await chooseBrowserFile(
    () => tap(tester, upload),
    SourceFile('voice-fixture.wav', _silentWav()),
    accept: '.wav,.mp3,.m4a,.mp4,.webm',
  );
  await wait(tester, find.text('Audio duration'));
  final duration = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextFormField),
  );
  await tester.enterText(duration, '1');
  final confirm = find.widgetWithText(FilledButton, 'Confirm');
  await tap(tester, confirm);
  await wait(tester, find.text('Play recording'));

  final transcribe = find.text('Transcribe with server');
  Future<void> submit() async {
    final enabledTranscribe = find.byWidgetPredicate(
      (widget) =>
          widget is OutlinedButton &&
          widget.onPressed != null &&
          widget.child is Text &&
          (widget.child as Text).data == 'Transcribe with server',
    );
    await tap(tester, enabledTranscribe);
    await wait(tester, find.text('Transcribe recording?'));
    await tap(tester, confirm);
  }

  // Earlier document and source journeys share the same authenticated
  // request budget. Start the deliberate provider failure in a fresh window,
  // otherwise a 429 can mask the fixture's first-attempt failure.
  await Future<void>.delayed(const Duration(seconds: 61));
  await submit();
  await wait(
    tester,
    find.text('Transcription failed. Check the audio and try again.'),
  );
  // The shared backend rate limiter has a one-minute fixed window.
  // Prior source-review requests can exhaust it in this combined scenario.
  // Keep the real limit enabled and allow the window to reset before retry.
  await Future<void>.delayed(const Duration(seconds: 61));
  await submit();
  await wait(tester, find.textContaining('Server transcript received.'));
  expect(transcribe, findsNothing);

  final editor = find.byWidgetPredicate(
    (widget) =>
        widget is TextField &&
        widget.decoration?.labelText == 'Editable transcript',
  );
  expect(
    tester.widget<TextField>(editor).controller?.text,
    'Library members must search the catalogue.',
  );
  const accepted = 'Library members must search by title';
  const rejected = 'Visitors must delete the catalogue';
  const edited = '$accepted. $rejected.';
  await tester.enterText(editor, edited);
  final publish = find.text('Save and open AI source review');
  await tap(tester, publish);
  await wait(
    tester,
    find.text('Confirm or remove the server transcript before continuing.'),
  );
  await tap(tester, find.text('Confirm transcript'));
  await wait(tester, find.text('Transcript confirmed.'));

  final draft = await api.get('$projectPath/drafts/current') as Map;
  final studio = (draft['draft'] as Map)['studioV7'] as Map;
  final transcriptId = studio['voiceTranscriptId'] as String;
  final transcript =
      await api.get(
            '$projectPath/input-intelligence/voice/transcripts/$transcriptId',
          )
          as Map;
  expect(transcript['status'], 'reviewed');
  expect(transcript['editableText'], edited);
  expect(transcript['revision'], 3);
  expect(studio['voiceTranscriptReviewed'], isTrue);

  await tap(tester, publish);
  await wait(tester, find.text(edited));
  await reviewLocalSuggestions(
    tester,
    api,
    id,
    wait,
    tap,
    accepted: accepted,
    rejected: rejected,
    revised: 'Library members search by book title',
    evidenceLabel: 'Studio voice transcript',
  );
  appRouter.go(intake);
  await tap(tester, voiceMode);
  await wait(tester, find.text('Reviewed transcript'));
  expect(tester.widget<TextField>(editor).controller?.text, edited);
  expect(tester.widget<TextField>(editor).enabled, isFalse);
}

Uint8List _silentWav() {
  const sampleRate = 8000;
  const dataLength = sampleRate * 2;
  final bytes = Uint8List(44 + dataLength);
  final header = ByteData.sublistView(bytes);
  bytes.setAll(0, 'RIFF'.codeUnits);
  header.setUint32(4, bytes.length - 8, Endian.little);
  bytes.setAll(8, 'WAVEfmt '.codeUnits);
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little);
  header.setUint16(22, 1, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, sampleRate * 2, Endian.little);
  header.setUint16(32, 2, Endian.little);
  header.setUint16(34, 16, Endian.little);
  bytes.setAll(36, 'data'.codeUnits);
  header.setUint32(40, dataLength, Endian.little);
  return bytes;
}
