import 'package:flutter/material.dart';
import '../../workspace/data/browser_audio_picker_stub.dart'
    if (dart.library.js_interop) '../../workspace/data/browser_audio_picker.dart'
    as audio_picker;
import '../../../l10n/language_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../../workspace/application/workspace_providers.dart';
import '../../workspace/domain/document_availability.dart';
import '../../../core/config/app_config.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../voice_processing/data/datasources/recorded_audio.dart';
import '../../voice_processing/data/datasources/browser_voice_recorder_stub.dart'
    if (dart.library.js_interop) '../../voice_processing/data/datasources/browser_voice_recorder.dart';
import '../data/studio_dictation_stub.dart'
    if (dart.library.js_interop) '../data/studio_dictation.dart';
import '../data/studio_source_text.dart';
import '../data/studio_input_repository.dart';
import '../domain/studio_state.dart';
import '../domain/studio_suggestions.dart';
import 'studio_shell.dart';
import 'studio_ui.dart';
import '../../privacy/data/external_ai_policy_repository.dart';
import '../../privacy/presentation/external_ai_policy_dialog.dart';

part 'studio_intake_documents.dart';
part 'studio_intake_voice.dart';
part 'studio_intake_preparation.dart';
part 'studio_intake_view.dart';
part 'studio_intake_voice_view.dart';
part 'studio_intake_audio_upload.dart';
part 'studio_intake_document_view.dart';

class StudioIntakePage extends ConsumerStatefulWidget {
  const StudioIntakePage({super.key, required this.projectId});
  final String projectId;
  @override
  ConsumerState<StudioIntakePage> createState() => _StudioIntakePageState();
}

class _StudioIntakePageState extends ConsumerState<StudioIntakePage> {
  String mode = 'Type', language = 'en-US';
  String? notice;

  Map<String, String> _serverDocumentReferences = const {};
  int? _documentReferenceGeneration;
  String? _documentReferenceProject;

  Future<void> _loadDocumentReferences(StudioController c) async {
    if (!mounted ||
        isLocalDemo ||
        !authSession.authenticated ||
        c.draft.documentIds.isEmpty) {
      return;
    }

    final generation = authSession.generation;
    final projectId = widget.projectId;

    try {
      final references = await StudioInputRepository(
        ref.read(apiClientProvider),
      ).listDocumentReferences(projectId);

      if (!mounted ||
          authSession.generation != generation ||
          widget.projectId != projectId) {
        return;
      }

      _refreshIntake(() {
        _serverDocumentReferences = references;
        _documentReferenceGeneration = generation;
        _documentReferenceProject = projectId;
      });
    } on ApiException {
      // Optional display metadata must not block the intake workflow.
    } on FormatException {
      // Never display references from an invalid server response.
    }
  }

  String? _documentReference(StudioDraft draft, String name) {
    final id = draft.documentIds[name];

    if (id == null) return null;

    if (_documentReferenceGeneration == authSession.generation &&
        _documentReferenceProject == widget.projectId) {
      final reference = _serverDocumentReferences[id.toLowerCase()];
      if (reference != null) return reference;
    }

    return draft.documentReferences[name];
  }

  bool busy = false,
      recording = false,
      dictating = false,
      voiceBusy = false,
      paused = false;
  final recorder = BrowserVoiceRecorder();
  final dictation = StudioDictation();
  RecordedAudio? audio;
  RecordedAudio? transcribedAudio;
  String? transcribedLanguage;
  bool get hasCurrentTranscription =>
      audio != null &&
      identical(audio, transcribedAudio) &&
      language == transcribedLanguage;
  final voice = TextEditingController();
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final c = studioFor(widget.projectId);
      await c.load(ref.read(apiClientProvider));
      if (!mounted) return;
      voice.text = c.draft.voiceTranscript;
      await _loadDocumentReferences(c);
    });
  }

  @override
  void dispose() {
    recorder.cancel();
    dictation.cancel();
    voice.dispose();
    super.dispose();
  }

  void _refreshIntake(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) => _buildIntake(context);
}
