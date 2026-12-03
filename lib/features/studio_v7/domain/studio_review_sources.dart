import 'package:uuid/uuid.dart';

import 'studio_models.dart';

/// Copies reviewed Studio text into the workspace's existing source section.
/// Existing source IDs stay stable so previously cited evidence still resolves.
void appendStudioReviewSources(Map<String, dynamic> draft, StudioDraft studio) {
  final nested = draft['sections'];
  final sections = nested is Map ? Map<String, dynamic>.from(nested) : draft;
  final raw = sections['sources'];
  if (raw != null && raw is! List) {
    throw const FormatException(
      'The draft contains an invalid sources section.',
    );
  }
  final sources = [...?raw as List?];
  final input = <(String, String)>[
    ('Studio project brief', studio.typedBrief ?? studio.idea),
    ('Studio voice transcript', studio.voiceTranscript),
    for (final entry in studio.sourceTexts.entries) (entry.key, entry.value),
  ];
  for (final (label, value) in input) {
    final text = value.trim();
    if (text.isEmpty ||
        sources.any(
          (row) => row is Map && row['text'] == text && row['label'] == label,
        )) {
      continue;
    }
    sources.add({
      'id': 'source-${const Uuid().v4()}',
      'type': 'text',
      'label': label,
      'text': text,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }
  sections['sources'] = sources;
  if (nested is Map) draft['sections'] = sections;
}
