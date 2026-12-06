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
  final inputs = <String, (String, String)>{
    'brief': (
      'Studio project brief',
      (studio.typedBrief ?? studio.idea).trim(),
    ),
    if (!studio.hasUnreviewedVoice)
      'voice': ('Studio voice transcript', studio.voiceTranscript.trim()),
    for (final entry in studio.sourceTexts.entries)
      'document:${entry.key}': (entry.key, entry.value.trim()),
  };
  // Legacy Studio rows used the same label/text pair for deduplication.
  // Recover an unambiguous key without replacing the evidence ID.
  final migrated = [
    for (final row in raw as List? ?? const [])
      if (row is Map && row['studioSourceKey'] == null && row['type'] == 'text')
        _migrateLegacySource(row, inputs)
      else
        row,
  ];
  final sources = [
    for (final row in migrated)
      if (row is Map && row['studioSourceKey'] is String)
        {
          ...row,
          'superseded':
              row['superseded'] == true ||
              (!(studio.hasUnreviewedVoice &&
                      row['studioSourceKey'] == 'voice') &&
                  inputs[row['studioSourceKey']]?.$2 != row['text']),
        }
      else
        row,
  ];
  for (final MapEntry(key: key, value: (label, text)) in inputs.entries) {
    if (text.isEmpty ||
        sources.any(
          (row) =>
              row is Map &&
              row['studioSourceKey'] == key &&
              row['text'] == text &&
              row['superseded'] != true,
        )) {
      continue;
    }
    sources.add({
      'id': 'source-${const Uuid().v4()}',
      'type': 'text',
      'label': label,
      'text': text,
      'studioSourceKey': key,
      'superseded': false,
      'createdAt': DateTime.now().toUtc().toIso8601String(),
    });
  }
  sections['sources'] = sources;
  if (nested is Map) draft['sections'] = sections;
}

Map _migrateLegacySource(Map row, Map<String, (String, String)> inputs) {
  final matches = inputs.entries.where(
    (entry) =>
        entry.value.$2.isNotEmpty &&
        entry.value.$1 == row['label'] &&
        entry.value.$2 == row['text'],
  );
  if (matches.length != 1) return row;
  return {...row, 'studioSourceKey': matches.single.key};
}
