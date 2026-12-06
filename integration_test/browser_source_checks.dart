import 'dart:js_interop';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/app/widgets.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_input_repository.dart';
import 'package:reqviora_frontend/features/workspace/data/browser_source_picker.dart';
import 'package:reqviora_frontend/features/workspace/data/workspace_repository.dart';
import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';
import 'package:web/web.dart' as web;

import 'browser_admin_mfa_checks.dart' show AdminFixtureInteract;
import 'fixtures/isolated_documents.dart';

void registerDocumentPickerChecks() {
  testWidgets('Cancelling a document selection lets the same input retry', (
    _,
  ) async {
    final input = web.HTMLInputElement();
    final picker = BrowserSourcePicker(input: input);
    final cancelled = picker.pick();
    input.dispatchEvent(web.Event('cancel'));
    expect(await cancelled.timeout(const Duration(seconds: 3)), isNull);

    final selection = picker.pick();
    final transfer = web.DataTransfer();
    transfer.items.add(web.File(['Study room'.toJS].toJS, 'requirements.txt'));
    input.files = transfer.files;
    input.dispatchEvent(web.Event('change'));
    final selected = await selection.timeout(const Duration(seconds: 3));
    expect(selected?.name, 'requirements.txt');
    expect(selected?.bytes, 'Study room'.codeUnits);
  });
}

Future<void> exerciseTypedSourceReview(
  WidgetTester tester,
  ApiClient api,
  String projectId,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap,
) async {
  const accepted = 'Students must reserve a study room';
  const rejected = 'Visitors must approve each reservation';
  const revised = 'Students reserve an available room';
  final project = '/projects/$projectId';
  final source = find.byKey(const ValueKey('source-content'));
  appRouter.go('$project/sources');
  await wait(tester, source);
  await tester.ensureVisible(source);
  await tester.enterText(source, '$accepted. $rejected.');
  await tap(tester, find.text('Save source'));
  await wait(tester, find.text('Text source saved with a source reference'));
  await tap(tester, find.text('Suggest using local rules'));
  await wait(
    tester,
    find.text('2 local-rule suggestions created · user review required'),
  );
  await tap(tester, find.text('Review suggestions'));

  Finder action(String candidate, String label) => find.descendant(
    of: find.ancestor(
      of: find.text(candidate),
      matching: find.byType(SurfaceCard),
    ),
    matching: find.text(label),
  );
  await tap(tester, action(accepted, 'Edit & Accept'));
  final fields = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextField),
  );
  expect(fields, findsNWidgets(2));
  await tester.enterText(fields.first, revised);
  await tap(tester, find.widgetWithText(FilledButton, 'Confirm'));
  await wait(tester, find.text(revised));
  await tap(tester, action(rejected, 'Reject'));
  await wait(tester, find.text('rejected'));

  await tap(tester, find.text('Continue to Builder'));
  expect(
    appRouter.routeInformationProvider.value.uri.path,
    '$project/builder/1',
  );
  final saved = await WorkspaceRepository(api).load(projectId);
  final candidates = saved.items('candidates');
  expect(
    candidates.singleWhere((row) => row['name'] == revised)['status'],
    'accepted',
  );
  expect(
    candidates.singleWhere((row) => row['name'] == rejected)['status'],
    'rejected',
  );
}

Future<String> exerciseDocumentSources(ApiClient api, String projectId) async {
  final repository = StudioInputRepository(api);
  final other =
      await api.post('/api/projects', {
            'name': 'Source isolation fixture',
            'description': 'A different disposable project',
          })
          as Map;
  final otherProject = other['id'] as String;
  for (final file in isolatedDocuments()) {
    final page = file.name.endsWith('.pdf') ? 1 : null;
    final document = await repository.uploadDocumentReceipt(projectId, file);
    final path = '/api/projects/$projectId/documents/${document.id}/parse';
    final complete = await api.post(path, {});
    expect(
      validateStudioDocumentText(complete, document.id),
      contains(isolatedDocumentText),
    );
    final segments = (complete as Map)['segments'] as List;
    final evidence = (segments.single as Map)['evidence'] as Map;
    expect(evidence['quote'], contains(isolatedDocumentText));
    expect(evidence['sourceId'], document.id);
    expect(evidence['pageNumber'], page);
    expect(
      await api.getBytes(
        '/api/projects/$projectId/documents/${document.id}/download',
      ),
      file.bytes,
    );
    await expectLater(
      repository.parseDocument(otherProject, document.id),
      throwsA(isA<ApiException>().having((e) => e.statusCode, 'status', 404)),
    );
  }
  expect(await repository.listDocumentReferences(otherProject), isEmpty);
  await expectLater(
    repository.uploadDocument(
      projectId,
      SourceFile('unsupported.exe', Uint8List(1)),
    ),
    throwsArgumentError,
  );
  return otherProject;
}

Future<void> exerciseReviewedDocument(
  WidgetTester tester,
  ApiClient api,
  String projectId,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap,
) async {
  final route = '/projects/$projectId/studio/input';
  final path = '/api/projects/$projectId/drafts/current';
  final input = StudioInputRepository(api);
  final file = isolatedDocuments().first;
  final receipt = await input.uploadDocumentReceipt(projectId, file);
  final extracted = await input.parseDocument(projectId, receipt.id);
  await api.put(path, {
    'draft': {
      'studioV7': {
        'sourceNames': [file.name],
        'sourceTexts': {file.name: extracted},
        'documentIds': {file.name: receipt.id},
      },
    },
  });

  appRouter.go(route);
  await tap(tester, find.widgetWithText(ChoiceChip, 'Documents'));
  await wait(tester, find.text(file.name));
  final edit = find.text('View / edit text');
  final editor = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextFormField),
  );
  final save = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text('Save'),
  );
  await tap(tester, edit);
  expect(tester.widget<TextFormField>(editor).initialValue, extracted);
  const reviewed = 'Learners must reserve an available room.';
  await tester.enterText(editor, reviewed);
  await tap(tester, save);
  await tap(tester, find.text('Save and open AI source review'));
  await wait(tester, find.text(reviewed));
  final readback = await api.get(path) as Map;
  final stored = (readback['draft'] as Map)['studioV7'] as Map;
  expect((stored['sourceTexts'] as Map)[file.name], reviewed);
  expect((stored['documentIds'] as Map)[file.name], receipt.id);
}
