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

  test('Matching legacy sources retain IDs and are not duplicated', () {
    final studio = StudioDraft()..typedBrief = 'Track orders';
    studio.sourceTexts['orders.pdf'] = 'Export totals';
    final draft = <String, dynamic>{
      'sources': [
        {
          'id': 'legacy-brief',
          'type': 'text',
          'label': 'Studio project brief',
          'text': 'Track orders',
        },
        {
          'id': 'legacy-document',
          'type': 'text',
          'label': 'orders.pdf',
          'text': 'Export totals',
        },
      ],
    };
    appendStudioReviewSources(draft, studio);
    appendStudioReviewSources(draft, studio);
    final rows = (draft['sources'] as List).cast<Map>();
    expect(rows.map((row) => row['id']), ['legacy-brief', 'legacy-document']);
    expect(rows.map((row) => row['studioSourceKey']), [
      'brief',
      'document:orders.pdf',
    ]);
    expect(rows.every((row) => row['superseded'] == false), isTrue);
  });

  test('Document IDs survive draft restoration', () {
    final studio = StudioDraft();
    studio.sourceNames.add('orders.pdf');
    studio.documentIds['orders.pdf'] = 'stored-document';
    final restored = StudioDraft.fromJson(studio.toJson());
    expect(restored.documentIds, studio.documentIds);
    expect(StudioDraft.fromJson({}).documentIds, isEmpty);
  });

  test(
    'Server transcript is published only after review and survives reopening',
    () {
      final draft = <String, dynamic>{};
      final studio = StudioDraft()..voiceTranscript = 'Reviewed earlier';
      appendStudioReviewSources(draft, studio);
      studio
        ..voiceTranscript = 'Pending transcript'
        ..voiceTranscriptId = '11111111-1111-4111-8111-111111111111';
      final reopened = StudioDraft.fromJson(studio.toJson());
      expect(reopened.hasUnreviewedVoice, isTrue);
      appendStudioReviewSources(draft, reopened);
      expect((draft['sources'] as List).single['text'], 'Reviewed earlier');
      expect((draft['sources'] as List).single['superseded'], isFalse);

      reopened.voiceTranscriptReviewed = true;
      appendStudioReviewSources(draft, reopened);
      expect((draft['sources'] as List).first['superseded'], isTrue);
      expect((draft['sources'] as List).last['text'], 'Pending transcript');
      expect(
        StudioDraft.fromJson(reopened.toJson()).hasUnreviewedVoice,
        isFalse,
      );
    },
  );

  test(
    'Editing and removing Studio sources preserves evidence but retires old input',
    () {
      final studio = StudioDraft();
      studio.sourceTexts['orders.pdf'] = 'Old text';
      final draft = <String, dynamic>{};
      appendStudioReviewSources(draft, studio);
      final original = Map.of((draft['sources'] as List).single as Map);

      studio.sourceTexts['orders.pdf'] = 'Reviewed text';
      appendStudioReviewSources(draft, studio);
      final rows = (draft['sources'] as List).cast<Map>();
      expect(rows.first, containsPair('id', original['id']));
      expect(rows.first, containsPair('text', 'Old text'));
      expect(rows.first['superseded'], isTrue);
      expect(
        rows.where((row) => row['superseded'] != true).single['text'],
        'Reviewed text',
      );

      studio.sourceTexts.clear();
      appendStudioReviewSources(draft, studio);
      expect(
        (draft['sources'] as List).cast<Map>().every(
          (row) => row['superseded'] == true,
        ),
        isTrue,
      );
    },
  );

  test('Removing reviewed voice retires its evidence without reusing its ID', () {
    final draft = <String, dynamic>{};
    final studio =
        StudioDraft()
          ..typedBrief = ''
          ..voiceTranscript = 'Members must search by title'
          ..voiceTranscriptId = '11111111-1111-4111-8111-111111111111'
          ..voiceTranscriptReviewed = true;
    appendStudioReviewSources(draft, studio);
    final original = Map.of((draft['sources'] as List).single as Map);

    studio
      ..voiceTranscript = ''
      ..voiceTranscriptId = null
      ..voiceTranscriptReviewed = false;
    appendStudioReviewSources(draft, studio);
    final retired = (draft['sources'] as List).single as Map;
    expect(retired['id'], original['id']);
    expect(retired['text'], original['text']);
    expect(retired['superseded'], isTrue);

    studio
      ..voiceTranscript = 'Members must search by author'
      ..voiceTranscriptId = '22222222-2222-4222-8222-222222222222';
    appendStudioReviewSources(draft, studio);
    expect((draft['sources'] as List).single, retired);

    studio.voiceTranscriptReviewed = true;
    appendStudioReviewSources(draft, studio);
    final rows = (draft['sources'] as List).cast<Map>();
    expect(rows, hasLength(2));
    expect(rows.first, retired);
    expect(rows.last['id'], isNot(original['id']));
    expect(rows.last['text'], 'Members must search by author');
    expect(rows.last['superseded'], isFalse);
  });
}
