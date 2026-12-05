import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_models.dart';

const documentId = '12345678-1234-1234-1234-123456789abc';
const filename = 'requirements.pdf';

StudioDraft documentDraft() {
  return StudioDraft()
    ..sourceNames.add(filename)
    ..documentIds[filename] = documentId
    ..documentReferences[filename] = 'DOC-000001';
}

void main() {
  test('document reference survives draft round trip', () {
    final restored = StudioDraft.fromJson(documentDraft().toJson());

    expect(restored.documentReferences[filename], 'DOC-000001');
    expect(restored.documentIds[filename], documentId);
  });

  test('legacy draft without references remains compatible', () {
    final json = documentDraft().toJson()..remove('documentReferences');

    final restored = StudioDraft.fromJson(json);

    expect(restored.documentReferences, isEmpty);
    expect(restored.documentIds[filename], documentId);
  });

  test('wrong reference prefix is ignored', () {
    final draft = documentDraft()..documentReferences[filename] = 'PRJ-000001';

    final restored = StudioDraft.fromJson(draft.toJson());

    expect(restored.documentReferences, isEmpty);
    expect(restored.documentIds[filename], documentId);
  });

  test('malformed document reference is ignored', () {
    final draft = documentDraft()..documentReferences[filename] = 'DOC-invalid';

    expect(StudioDraft.fromJson(draft.toJson()).documentReferences, isEmpty);
  });

  test('reference without internal document identity is ignored', () {
    final draft = documentDraft()..documentIds.remove(filename);

    expect(StudioDraft.fromJson(draft.toJson()).documentReferences, isEmpty);
  });

  test('reference without an associated source is ignored', () {
    final draft = documentDraft()..sourceNames.remove(filename);

    expect(StudioDraft.fromJson(draft.toJson()).documentReferences, isEmpty);
  });

  test('non-string reference value is ignored safely', () {
    final json = documentDraft().toJson();
    json['documentReferences'] = {filename: 123456};

    expect(StudioDraft.fromJson(json).documentReferences, isEmpty);
  });

  test('malformed reference collection is ignored safely', () {
    final json = documentDraft().toJson();
    json['documentReferences'] = ['DOC-000001'];

    expect(StudioDraft.fromJson(json).documentReferences, isEmpty);
  });
}
