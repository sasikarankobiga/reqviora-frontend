import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_models.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_review_sources.dart';

void main() {
  test(
    'Publishing preserves existing sources, workflow data, and evidence IDs',
    () {
      final studio =
          StudioDraft()
            ..typedBrief = '  Track orders  '
            ..voiceTranscript = 'Send a receipt';
      studio.sourceTexts['orders.pdf'] = 'Export order totals';
      final existing = {'id': 'source-existing', 'text': 'Old material'};
      final sections = <String, dynamic>{
        'sources': [existing],
        'theme': {'id': 'a'},
      };
      final draft = <String, dynamic>{
        'sections': sections,
        'guidedBuilder': {'version': 1},
      };
      appendStudioReviewSources(draft, studio);
      final first = List.of((draft['sections'] as Map)['sources'] as List);
      appendStudioReviewSources(draft, studio);
      expect((draft['sections'] as Map)['sources'], first);
      expect(first.first, existing);
      expect(first.skip(1).map((entry) => entry['text']), [
        'Track orders',
        'Send a receipt',
        'Export order totals',
      ]);
      expect((draft['sections'] as Map)['theme'], {'id': 'a'});
      expect(draft['guidedBuilder'], {'version': 1});
      expect(sections['sources'], [existing]);
    },
  );

  test('Document IDs survive draft restoration', () {
    final studio = StudioDraft();
    studio.sourceNames.add('orders.pdf');
    studio.documentIds['orders.pdf'] = 'stored-document';
    final restored = StudioDraft.fromJson(studio.toJson());
    expect(restored.documentIds, studio.documentIds);
    expect(StudioDraft.fromJson({}).documentIds, isEmpty);
  });
}
