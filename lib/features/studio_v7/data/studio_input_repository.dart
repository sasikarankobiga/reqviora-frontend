import '../../../core/network/api_client.dart';
import '../../../core/business_reference.dart';
import '../../../core/auth/auth_session.dart';
import '../../voice_processing/data/datasources/recorded_audio.dart';
import '../../workspace/domain/source_picker.dart';

typedef StudioTranscript = ({String id, String text});

class StudioInputRepository {
  const StudioInputRepository(this.api);

  final ApiClient api;

  Future<String> uploadDocument(String projectId, SourceFile file) async {
    final receipt = await uploadDocumentReceipt(projectId, file);
    return receipt.id;
  }

  Future<({String id, String? referenceId})> uploadDocumentReceipt(
    String projectId,
    SourceFile file,
  ) async {
    final receipt = await api.uploadSource(projectId, 0, file.name, file.bytes);
    final id = receipt['id'];
    if (receipt['projectId'] != projectId ||
        id is! String ||
        !RegExp(
          r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
        ).hasMatch(id)) {
      throw const FormatException('Invalid document upload receipt.');
    }
    return (
      id: id,
      referenceId: readBusinessReference(receipt['referenceId'], 'DOC'),
    );
  }

  Future<Map<String, String>> listDocumentReferences(String projectId) async {
    final result = await api.get('/api/projects/$projectId/documents');

    if (result is! List) {
      throw const FormatException('Invalid document list response.');
    }

    final references = <String, String>{};
    final seen = <String>{};
    final uuid = RegExp(
      r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
    );

    for (final item in result) {
      if (item is! Map || item['projectId'] != projectId) {
        throw const FormatException('Invalid document project identity.');
      }

      final id = item['id'];

      if (id is! String || !uuid.hasMatch(id) || !seen.add(id.toLowerCase())) {
        throw const FormatException('Invalid document identity.');
      }

      final reference = readBusinessReference(item['referenceId'], 'DOC');

      if (reference != null) {
        references[id.toLowerCase()] = reference;
      }
    }

    return references;
  }

  Future<String> parseDocument(
    String projectId,
    String documentId, {
    bool useOcr = false,
  }) async {
    final action = useOcr ? 'ocr' : 'parse';
    final result = await api.post(
      '/api/projects/$projectId/documents/${Uri.encodeComponent(documentId)}/$action',
      {},
    );
    return validateStudioDocumentText(result, documentId);
  }

  Future<String> transcribe(
    String projectId,
    RecordedAudio audio,
    String language,
  ) async => (await transcribeDraft(projectId, audio, language)).text;

  Future<StudioTranscript> transcribeDraft(
    String projectId,
    RecordedAudio audio,
    String language,
  ) async {
    final result = await api.transcribeAudio(
      projectId: projectId,
      filename: audio.name,
      bytes: audio.bytes,
      languageCode: language,
      durationSeconds: audio.durationSeconds,
      consentGranted: true,
    );
    final text = validateStudioTranscript(result, language);
    return (id: result['transcriptId'] as String, text: text);
  }

  Future<void> confirmTranscript(
    String projectId,
    String transcriptId,
    String editedText,
  ) async {
    final text = editedText.trim();
    if (!_validTranscriptId(transcriptId) ||
        text.isEmpty ||
        text.length > 100000) {
      throw ArgumentError('Invalid transcript confirmation.');
    }
    final generation = authSession.generation;
    void checkSession() {
      if (generation != authSession.generation) {
        throw const ApiException(401, 'The account session changed.');
      }
    }

    final path =
        '/api/projects/$projectId/input-intelligence/voice/transcripts/$transcriptId';
    final current = _transcriptResource(await api.get(path), transcriptId);
    checkSession();
    if (current.text != text && (current.reviewed || current.revision != 1)) {
      throw const ApiException(409, 'The saved transcript has changed.');
    }
    if (current.reviewed) return;

    var revision = current.revision;
    if (current.text != text) {
      final edit = _transcriptResource(
        await api.put(path, {'expectedRevision': revision, 'editedText': text}),
        transcriptId,
      );
      checkSession();
      if (edit.reviewed || edit.revision != revision + 1 || edit.text != text) {
        throw const FormatException('Invalid transcript edit response.');
      }
      revision = edit.revision;
    }
    final reviewed = _transcriptResource(
      await api.post('$path/review', {
        'expectedRevision': revision,
        'acknowledgedByUser': true,
      }),
      transcriptId,
    );
    checkSession();
    if (!reviewed.reviewed ||
        reviewed.revision != revision + 1 ||
        reviewed.text != text) {
      throw const FormatException('Invalid transcript review response.');
    }
  }
}

bool _validTranscriptId(Object? value) =>
    value is String &&
    RegExp(
      r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
    ).hasMatch(value) &&
    value != '00000000-0000-0000-0000-000000000000';

({int revision, String text, bool reviewed}) _transcriptResource(
  Object? result,
  String expectedId,
) {
  if (result is! Map ||
      result['transcriptId'] != expectedId ||
      result['revision'] is! int ||
      (result['revision'] as int) < 1 ||
      result['editableText'] is! String ||
      !const ['draft', 'reviewed'].contains(result['status'])) {
    throw const FormatException('Invalid saved transcript response.');
  }
  return (
    revision: result['revision'] as int,
    text: result['editableText'] as String,
    reviewed: result['status'] == 'reviewed',
  );
}

/// Validates the initial transcript against the backend's draft contract.
String validateStudioTranscript(Map<String, dynamic> result, String language) {
  bool validText(Object? value, int limit) =>
      value is String && value.trim().isNotEmpty && value.length <= limit;

  final text = result['editableText'];
  final segments = result['segments'];
  if (!_validTranscriptId(result['transcriptId']) ||
      !_validTranscriptId(result['audioFileId']) ||
      result['languageCode'] != language ||
      result['revision'] != 1 ||
      !validText(result['originalText'], 100000) ||
      !validText(text, 100000) ||
      segments is! List ||
      segments.isEmpty ||
      segments.length > 5000) {
    throw const FormatException('Invalid server transcript response.');
  }
  var previousEnd = 0;
  for (final segment in segments) {
    if (segment is! Map ||
        segment['startMs'] is! int ||
        segment['endMs'] is! int ||
        (segment['startMs'] as int) < previousEnd ||
        (segment['endMs'] as int) <= (segment['startMs'] as int) ||
        !validText(segment['text'], 20000)) {
      throw const FormatException('Invalid server transcript segment.');
    }
    previousEnd = segment['endMs'] as int;
  }
  return text as String;
}

/// Validates the document parser response before presenting extracted text.
String validateStudioDocumentText(Object? result, String documentId) {
  if (result is! Map ||
      result['uploadedFileId'] is! String ||
      (result['uploadedFileId'] as String).toLowerCase() !=
          documentId.toLowerCase() ||
      result['segments'] is! List) {
    throw const FormatException('Invalid document parse response.');
  }
  final raw = result['segments'] as List;
  if (raw.length > 100000) {
    throw const FormatException('Too many document segments.');
  }
  final segments = <int, String>{};
  for (final segment in raw) {
    if (segment is! Map ||
        segment['sequence'] is! int ||
        (segment['sequence'] as int) < 0 ||
        segment['text'] is! String ||
        (segment['text'] as String).trim().isEmpty ||
        segments.containsKey(segment['sequence'])) {
      throw const FormatException('Invalid document text segment.');
    }
    segments[segment['sequence'] as int] = segment['text'] as String;
  }
  final order = segments.keys.toList()..sort();
  return order.map((key) => segments[key]!).join('\n\n').trim();
}
