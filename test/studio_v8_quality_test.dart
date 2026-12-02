import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_quality.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_export.dart';

void main() {
  test('quality checker detects missing information and low contrast', () {
    final draft = StudioDraft();
    draft.primaryColor = 0xFFF9FAFB;
    final report = StudioQuality.evaluate(draft);
    expect(report.blocking, greaterThan(0));
    expect(report.findings.any((f) => f.category == 'Color contrast'), isTrue);
  });

  test('dark text on white meets contrast threshold', () {
    expect(StudioQuality.contrast(0xFF000000, 0xFFFFFFFF), greaterThan(20));
  });

  test('local working draft ZIP includes logo image as a separate asset', () {
    final draft = StudioDraft();
    draft.name = 'Library';
    draft.audience = 'Students';
    draft.idea = 'Book lookup and checkout UI';
    draft.logoData = 'data:image/png;base64,aGVsbG8=';
    draft.assets.add({'name':'Hero','data':'data:image/png;base64,aGVsbG8='});
    draft.screens.add(StudioScreen(id:'home',name:'Home',features:['Book search']));
    final result = buildStudioDraftZip(draft,'local-library');
    expect(result.fileNames, contains('project.json'));
    expect(result.fileNames, contains('assets/logo.png'));
    expect(result.fileNames, contains('assets/image-1.png'));
    expect(result.fileNames, contains('manifest.json'));
    expect(result.bytes, isNotEmpty);
  });

  test('controller undo and redo preserve changed draft content', () {
    final c = StudioController('unit-v8');
    final original = c.draft.name;
    c.change(() => c.draft.name = 'Example');
    expect(c.canUndo, isTrue);
    c.undo();
    expect(c.draft.name, original);
    expect(c.canRedo, isTrue);
    c.redo();
    expect(c.draft.name, 'Example');
  });
}
