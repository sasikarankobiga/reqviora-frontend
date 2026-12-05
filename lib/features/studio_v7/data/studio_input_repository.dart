import '../../../core/network/api_client.dart';
import '../../../core/business_reference.dart';
import '../../voice_processing/data/datasources/recorded_audio.dart';
import '../../workspace/domain/source_picker.dart';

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
    if (result is! Map ||
        result['uploadedFileId'] != documentId ||
        result['segments'] is! List) {
      throw const FormatException('Invalid document parse response.');
    }
    final segments = <int, String>{};
    for (final segment in result['segments'] as List) {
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

  Future<String> transcribe(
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
    final text = result['editableText'];
    final id = result['transcriptId'];
    if (id is! String ||
        !RegExp(
          r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
        ).hasMatch(id) ||
        id == '00000000-0000-0000-0000-000000000000' ||
        text is! String ||
        text.trim().isEmpty ||
        text.length > 100000) {
      throw const FormatException(
        'No reviewable server transcript was returned.',
      );
    }
    return text;
  }
}
