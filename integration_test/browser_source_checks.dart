import 'dart:js_interop';
import 'dart:js_interop_unsafe';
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
  // Finish the route transition before editing: the preceding intake route
  // can still be mounted while this page first becomes visible.
  await tester.pumpAndSettle();
  expect(appRouter.routeInformationProvider.value.uri.path, '$project/sources');
  final summary = find.byKey(const ValueKey('source-persisted-summary'));
  await wait(tester, summary);
  final before = tester.widget<Text>(summary).data!;
  final sourceCount = int.parse(
    RegExp(r'Saved sources: (\d+)').firstMatch(before)!.group(1)!,
  );
  const entered = '$accepted. $rejected.';
  await tester.ensureVisible(source);
  await tester.enterText(source, entered);
  await tester.pump();
  expect(tester.widget<TextField>(source).controller?.text, entered);
  final save = find.byKey(const ValueKey('source-save-button'));
  await wait(tester, save);
  await tester.ensureVisible(save);
  await tester.pumpAndSettle();
  expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
  expect(save.hitTestable(), findsOneWidget);
  await tap(tester, save);
  // Wait for the refreshed draft's durable summary, not transient notices
  // or the editor's own text. Retain independent server and UI assertions.
  await wait(
    tester,
    find.byWidgetPredicate(
      (widget) =>
          widget is Text &&
          widget.key == const ValueKey('source-persisted-summary') &&
          (widget.data ?? '').startsWith('Saved sources: ${sourceCount + 1} ·'),
    ),
  );
  final savedSource = await WorkspaceRepository(api).load(projectId);
  expect(
    savedSource
        .items('sources')
        .where(
          (row) =>
              row['text'] == '$accepted. $rejected.' &&
              (row['id'] as String).isNotEmpty,
        ),
    hasLength(1),
  );
  await wait(
    tester,
    find.descendant(of: find.byType(ListTile), matching: find.text(entered)),
  );
  await reviewLocalSuggestions(
    tester,
    api,
    projectId,
    wait,
    tap,
    accepted: accepted,
    rejected: rejected,
    revised: revised,
  );
}

Future<void> reviewLocalSuggestions(
  WidgetTester tester,
  ApiClient api,
  String projectId,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap, {
  required String accepted,
  required String rejected,
  required String revised,
  String? evidenceLabel,
}) async {
  final project = '/projects/$projectId';
  await tap(tester, find.text('Suggest using local rules'));
  await wait(tester, find.textContaining('Saved suggestions: 2'));
  final generated = await WorkspaceRepository(api).load(projectId);
  final matching = generated
      .items('candidates')
      .where((row) => row['name'] == accepted || row['name'] == rejected);
  expect(matching, hasLength(2));
  expect(matching.every((row) => row['status'] == 'suggested'), isTrue);
  await tap(tester, find.text('Review suggestions'));

  Finder candidateCard(String candidate) => find.ancestor(
    of: find.text(candidate),
    matching: find.byType(SurfaceCard),
  );
  Finder action(String candidate, String label) =>
      find.descendant(of: candidateCard(candidate), matching: find.text(label));
  if (evidenceLabel != null) {
    await wait(
      tester,
      find.descendant(
        of: candidateCard(accepted),
        matching: find.text('Evidence: $evidenceLabel'),
      ),
    );
  }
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
  await wait(tester, find.text('Accepted source requirements'));
  expect(find.text(revised), findsOneWidget);
  expect(find.text(rejected), findsNothing);
  final saved = await WorkspaceRepository(api).load(projectId);
  final candidates = saved.items('candidates');
  final selected = candidates.singleWhere((row) => row['name'] == revised);
  expect(selected['status'], 'accepted');
  expect(selected['sourceQuote'], accepted);
  expect(
    candidates.singleWhere((row) => row['name'] == rejected)['status'],
    'rejected',
  );
  if (evidenceLabel != null) {
    final source = saved
        .items('sources')
        .singleWhere((row) => row['id'] == selected['sourceId']);
    expect(source['label'], evidenceLabel);
    expect(source['text'], contains(accepted));
  }
}

Future<String> exerciseDocumentSources(ApiClient api, String projectId) async {
  final repository = StudioInputRepository(api);
  final other = await api.post('/api/projects', {
    'name': 'Source isolation fixture',
    'description': 'A different disposable project',
  }) as Map;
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
  appRouter.go(route);
  await tap(tester, find.widgetWithText(ChoiceChip, 'Documents'));
  final upload = find.widgetWithText(OutlinedButton, 'Upload document');
  final files = isolatedDocuments();

  await chooseBrowserFile(() => tap(tester, upload), null);
  expect(find.text('Process document?'), findsNothing);
  await chooseBrowserFile(
    () => tap(tester, upload),
    SourceFile('empty.txt', Uint8List(0)),
  );
  await wait(
    tester,
    find.text('Upload failed. Check the document and try again.'),
  );

  Finder document(String name) => find.widgetWithText(ListTile, name);
  for (final file in files) {
    await chooseBrowserFile(() => tap(tester, upload), file);
    await wait(tester, find.text('Process document?'));
    await tap(tester, find.widgetWithText(FilledButton, 'Confirm'));
    await wait(
      tester,
      find.descendant(
        of: document(file.name),
        matching: find.text('Text available'),
      ),
    );
  }

  final file = files.first;
  final edit = find.descendant(
    of: document(file.name),
    matching: find.text('View / edit text'),
  );
  final editor = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.byType(TextFormField),
  );
  final save = find.descendant(
    of: find.byType(AlertDialog),
    matching: find.text('Save'),
  );
  await tap(tester, edit);
  expect(
    tester.widget<TextFormField>(editor).initialValue,
    contains(isolatedDocumentText),
  );
  const accepted = 'Learners must reserve an available room';
  const rejected = 'Guests must approve reservations';
  const reviewed = '$accepted. $rejected.';
  await tester.enterText(editor, reviewed);
  await tap(tester, save);
  await tap(tester, find.text('Save and open AI source review'));
  await wait(tester, find.text(reviewed));
  final readback = await api.get(path) as Map;
  final stored = (readback['draft'] as Map)['studioV7'] as Map;
  expect((stored['sourceTexts'] as Map)[file.name], reviewed);
  final documentIds = stored['documentIds'] as Map;
  expect(documentIds.keys, containsAll(files.map((file) => file.name)));
  expect(documentIds.values.toSet(), hasLength(files.length));

  appRouter.go(route);
  await tap(tester, find.widgetWithText(ChoiceChip, 'Documents'));
  await tap(tester, edit);
  expect(tester.widget<TextFormField>(editor).initialValue, reviewed);
  await tap(tester, find.widgetWithText(TextButton, 'Cancel'));

  appRouter.go('/projects/$projectId/sources');
  const revised = 'Learners reserve a room during library hours';
  await reviewLocalSuggestions(
    tester,
    api,
    projectId,
    wait,
    tap,
    accepted: accepted,
    rejected: rejected,
    revised: revised,
    evidenceLabel: file.name,
  );
  appRouter.go('/projects');
  await wait(tester, find.text('Create New Project'));
  appRouter.go('/projects/$projectId/builder/2');
  await wait(tester, find.text(revised));
  expect(find.text('Evidence: ${file.name}'), findsOneWidget);
  expect(find.text(rejected), findsNothing);
}

// Replace the operating-system dialog for one click. The application's real
// input, file reader, consent prompt and upload all run unchanged.
Future<void> chooseBrowserFile(
  Future<void> Function() select,
  SourceFile? file, {
  String accept = '.pdf,.docx,.txt',
}) async {
  final prototype = globalContext
      .getProperty<JSObject>('HTMLInputElement'.toJS)
      .getProperty<JSObject>('prototype'.toJS);
  final property = 'click'.toJS;
  final original = prototype.getProperty<JSFunction>(property);
  var opened = false;
  prototype.setProperty(
    property,
    ((web.HTMLInputElement input) {
      opened = true;
      expect(input.accept, accept);
      if (file == null) {
        input.dispatchEvent(web.Event('cancel'));
        return;
      }
      final transfer = web.DataTransfer();
      transfer.items.add(web.File([file.bytes.toJS].toJS, file.name));
      input.files = transfer.files;
      input.dispatchEvent(web.Event('change'));
    }).toJSCaptureThis,
  );
  try {
    await select();
    expect(opened, isTrue);
  } finally {
    prototype.setProperty(property, original);
  }
}
