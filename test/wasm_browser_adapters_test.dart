@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/demo/demo_storage.dart';
import 'package:reqviora_frontend/features/background_jobs/data/repositories/ai_job_recovery_store.dart';
import 'package:reqviora_frontend/features/background_jobs/data/repositories/ai_job_recovery_store_web.dart';
import 'package:reqviora_frontend/features/studio_v7/data/logo_picker.dart';
import 'package:reqviora_frontend/features/workspace/application/workspace_providers.dart';
import 'package:reqviora_frontend/features/workspace/data/browser_audio_picker.dart';
import 'package:reqviora_frontend/features/workspace/data/browser_source_picker.dart';
import 'package:reqviora_frontend/features/workspace/domain/blueprint_recovery_store.dart';
import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:web/web.dart' as web;

void selectFile(web.HTMLInputElement input, String name, String type) {
  final transfer = web.DataTransfer();
  final bytes = Uint8List.fromList([1, 2, 3]);
  transfer.items.add(
    web.File([bytes.toJS].toJS, name, web.FilePropertyBag(type: type)),
  );
  input.files = transfer.files;
  input.dispatchEvent(web.Event('change'));
}

void main() {
  if (const bool.fromEnvironment('REQVIORA_VERIFY_WASM')) {
    test('Executes with dart2wasm', () {
      expect(const bool.fromEnvironment('dart.tool.dart2wasm'), isTrue);
    });
  }

  test('Tamil preference is restored from browser storage', () {
    addTearDown(resetAppLocalePreference);
    selectAppLocale(const Locale('ta'));
    expect(web.window.localStorage.getItem('reqviora.language.v1'), 'ta');
    appLocale.value = const Locale('en');
    restoreAppLocalePreference();
    expect(appLocale.value, const Locale('ta'));
  });

  test('Preview data persists in browser storage and can be cleared', () {
    const key = 'browser-adapter-test';
    addTearDown(() => demoRemove(key));
    demoWrite(key, 'preview');
    expect(web.window.localStorage.getItem('reqviora-demo-v7:$key'), 'preview');
    expect(demoRead(key), 'preview');
    demoRemove(key);
    expect(demoRead(key), isNull);
  });

  test('Unsaved Blueprint edits restore through the platform adapter', () {
    const store = BlueprintRecoveryStore();
    const project = 'browser-adapter-test';
    addTearDown(() => store.clear(project));
    store.save(project, 2, {'title': 'Unsaved title'});
    expect(store.restore(project, 2), {'title': 'Unsaved title'});
    expect(store.restore(project, 1), isNull);
  });

  test('AI job recovery persists for its owner', () {
    final store = BrowserAiJobRecoveryStore();
    const owner = '10000000-0000-4000-8000-000000000001';
    const other = '10000000-0000-4000-8000-000000000002';
    const job = '10000000-0000-4000-8000-000000000003';
    const project = '10000000-0000-4000-8000-000000000004';
    addTearDown(() => store.clear(owner));
    store.save(owner, const AiJobRecovery(jobId: job, projectId: project));
    expect(store.load(owner)?.jobId, job);
    expect(store.load(owner)?.projectId, project);
    expect(store.load(other), isNull);
  });

  test(
    'Workspace picks the browser source adapter and starts ZIP download',
    () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(container.read(sourcePickerProvider), isA<BrowserSourcePicker>());
      String? filename;
      final listener =
          ((web.Event event) {
            final target = event.target;
            if (target == null || !target.isA<web.HTMLAnchorElement>()) return;
            filename = (target as web.HTMLAnchorElement).download;
            event.preventDefault();
          }).toJS;
      web.document.addEventListener('click', listener);
      addTearDown(() => web.document.removeEventListener('click', listener));
      container.read(downloadPortProvider).saveZip('approved.zip', [1, 2, 3]);
      expect(filename, 'approved.zip');
    },
  );

  test('Audio picker preserves the browser file bytes', () async {
    final input = web.HTMLInputElement();
    final selected = pickAudioFile(picker: input);
    selectFile(input, 'recording.wav', 'audio/wav');
    expect((await selected)?.bytes, [1, 2, 3]);
  });

  test(
    'Logo picker returns a supported image and completes on cancel',
    () async {
      final input = web.HTMLInputElement();
      final selected = pickStudioLogo(picker: input);
      selectFile(input, 'logo.png', 'image/png');
      expect(await selected, 'data:image/png;base64,AQID');

      final cancelled = pickStudioLogo(picker: input);
      input.dispatchEvent(web.Event('cancel'));
      expect(await cancelled, isNull);
    },
  );

  test('Logo picker rejects an unsupported MIME type', () async {
    final input = web.HTMLInputElement();
    final selected = pickStudioLogo(picker: input);
    final assertion = expectLater(selected, throwsStateError);
    selectFile(input, 'logo.svg', 'image/svg+xml');
    await assertion;
  });
}
