import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../../workspace/application/workspace_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/auth/auth_session.dart';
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

class StudioIntakePage extends ConsumerStatefulWidget {
  const StudioIntakePage({super.key, required this.projectId});
  final String projectId;
  @override
  ConsumerState<StudioIntakePage> createState() => _StudioIntakePageState();
}

class _StudioIntakePageState extends ConsumerState<StudioIntakePage> {
  String mode = 'Type', language = 'en-US';
  String? notice;
  bool busy = false,
      recording = false,
      dictating = false,
      voiceBusy = false,
      paused = false;
  final recorder = BrowserVoiceRecorder();
  final dictation = StudioDictation();
  RecordedAudio? audio;
  final voice = TextEditingController();
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      final c = studioFor(widget.projectId);
      await c.load(ref.read(apiClientProvider));
      if (mounted) voice.text = c.draft.voiceTranscript;
    });
  }

  @override
  void dispose() {
    recorder.cancel();
    dictation.cancel();
    voice.dispose();
    super.dispose();
  }

  Future<void> upload(StudioController c) async {
    if (busy || c.draft.approved) return;
    final originalDraft = c.draft;
    final generation = authSession.generation;
    final projectId = widget.projectId;

    bool currentOperation() =>
        mounted &&
        authSession.generation == generation &&
        widget.projectId == projectId &&
        identical(c.draft, originalDraft);
    setState(() => busy = true);
    try {
      final file = await ref.read(sourcePickerProvider).pick();
      if (file == null || !mounted || !currentOperation() || !identical(c.draft, originalDraft) || c.draft.approved) return;
      if (!isLocalDemo) {
        if (c.draft.sourceNames.contains(file.name)) {
          setState(
            () =>
                notice =
                    uiText(context, 'This filename is already listed. Rename the new file or remove the existing draft reference first.', 'இந்தக் கோப்புப் பெயர் ஏற்கனவே உள்ளது. புதிய கோப்பின் பெயரை மாற்றவும் அல்லது பழைய வரைவுக் குறிப்பை நீக்கவும்.'),
          );
          return;
        }
        final consent = await confirmAction(
          context,
          uiText(context, 'Process document?', 'ஆவணத்தைச் செயலாக்கவா?'),
          uiText(context, 'The document will be uploaded to the project backend for local text extraction.', 'உரையைப் பிரித்தெடுக்க ஆவணம் திட்டத்தின் பின்தளத்தில் பதிவேற்றப்படும்.'),
        );
        if (!consent || !mounted ||
            !currentOperation() ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved) {
          return;
        }
        final repository = StudioInputRepository(ref.read(apiClientProvider));
        final id = await repository.uploadDocument(widget.projectId, file);
        if (!mounted ||
            !currentOperation() ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved ||
            c.draft.sourceNames.contains(file.name)) {
          return;
        }
        c.change(() {
          c.draft.documentIds[file.name] = id;
          c.draft.sourceNames.add(file.name);
        });
        await parseDocument(c, file.name);
        return;
      }
      final text = extractStudioSource(file);
      if (!mounted) return;
      c.change(() {
        if (!c.draft.sourceNames.contains(file.name)) {
          c.draft.sourceNames.add(file.name);
        }
        if (text != null) {
          c.draft.sourceTexts[file.name] = text.substring(
            0,
            text.length.clamp(0, 50000).toInt(),
          );
        }
      });
      setState(
        () =>
            notice =
                text == null
                    ? uiText(context, 'PDF attached. Local PDF text extraction is unavailable; use Add extracted text before analysis.', 'PDF இணைக்கப்பட்டது. உள்ளூர் PDF உரைப் பிரித்தெடுத்தல் கிடைக்கவில்லை. பகுப்பாய்வுக்கு முன் உரையைச் சேர்க்கவும்.')
                    : uiText(context, 'Document text extracted. Review or edit before analysis.', 'ஆவண உரை பிரித்தெடுக்கப்பட்டது. பகுப்பாய்வுக்கு முன் சரிபார்க்கவும் அல்லது திருத்தவும்.'),
      );
    } catch (e) {
      if (currentOperation()) setState(() => notice = uiText(context, 'Upload failed: $e', 'பதிவேற்றம் தோல்வியடைந்தது: $e'));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> parseDocument(
    StudioController c,
    String name, {
    bool useOcr = false,
  }) async {
    final originalDraft = c.draft;
    final generation = authSession.generation;
    final projectId = widget.projectId;

    bool currentOperation() =>
        mounted &&
        authSession.generation == generation &&
        widget.projectId == projectId &&
        identical(c.draft, originalDraft);
    final originalText = originalDraft.sourceTexts[name];
    final id = originalDraft.documentIds[name];
    if (id == null || originalDraft.approved) return;
    if (useOcr) {
      final confirmed = await confirmAction(
        context,
        uiText(context, 'Use external OCR?', 'வெளிப்புற OCR சேவையைப் பயன்படுத்தவா?'),
        uiText(context, 'The PDF will be sent to the configured OCR provider for text extraction.', 'உரையைப் பிரித்தெடுக்க PDF கோப்பு அமைக்கப்பட்ட OCR சேவைக்கு அனுப்பப்படும்.'),
      );
      if (!mounted || !confirmed || !currentOperation() || !identical(c.draft, originalDraft) || c.draft.approved || c.draft.documentIds[name] != id || c.draft.sourceTexts[name] != originalText) return;
    }
    setState(() => busy = true);
    try {
      final text = await StudioInputRepository(
        ref.read(apiClientProvider),
      ).parseDocument(widget.projectId, id, useOcr: useOcr);
      if (!mounted ||
          !currentOperation() ||
          !identical(c.draft, originalDraft) ||
          c.draft.approved ||
          c.draft.documentIds[name] != id ||
          c.draft.sourceTexts[name] != originalText) {
        return;
      }
      if (text.isNotEmpty) {
        c.change(() => c.draft.sourceTexts[name] = text);
      }
      setState(
        () =>
            notice =
                text.isEmpty
                    ? uiText(context, 'The server returned no text. OCR may be required.', 'பின்தளத்திலிருந்து உரை கிடைக்கவில்லை. OCR தேவைப்படலாம்.')
                    : uiText(context, 'Server text is ready to review.', 'பின்தள உரை மதிப்பாய்வுக்குத் தயாராக உள்ளது.'),
      );
    } catch (e) {
      if (currentOperation()) {
        setState(
          () => notice = uiText(context, 'Document is uploaded, but extraction failed: $e', 'ஆவணம் பதிவேற்றப்பட்டது. ஆனால் உரையைப் பிரித்தெடுக்க முடியவில்லை: $e'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> transcribe(StudioController c) async {
    final recording = audio;
    if (recording == null || busy || c.draft.approved) return;
    final originalDraft = c.draft;
    final originalTranscript = originalDraft.voiceTranscript;
    final generation = authSession.generation;
    final projectId = widget.projectId;

    bool currentOperation() =>
        mounted &&
        authSession.generation == generation &&
        widget.projectId == projectId &&
        identical(c.draft, originalDraft);
    final originalLanguage = language;
    setState(() => busy = true);
    try {
      final consent = await confirmAction(
        context,
        uiText(context, 'Transcribe recording?', 'ஒலிப்பதிவை உரையாக மாற்றவா?'),
        uiText(context, 'Your recording will be sent to the project backend for voice processing.', 'குரல் செயலாக்கத்திற்காக உங்கள் ஒலிப்பதிவு திட்டத்தின் பின்தளத்திற்கு அனுப்பப்படும்.'),
      );
      if (!consent || !mounted ||
          !currentOperation() ||
          !identical(c.draft, originalDraft) ||
          c.draft.approved ||
          !identical(audio, recording) ||
          c.draft.voiceTranscript != originalTranscript ||
          language != originalLanguage) {
        return;
      }
      final text = await StudioInputRepository(
        ref.read(apiClientProvider),
      ).transcribe(
        widget.projectId,
        recording,
        language == 'en-US' ? 'en' : 'ta-LK',
      );
      if (!mounted ||
          !currentOperation() ||
          !identical(c.draft, originalDraft) ||
          c.draft.approved ||
          !identical(audio, recording) ||
          c.draft.voiceTranscript != originalTranscript ||
          language != originalLanguage) {
        return;
      }
      c.change(() => c.draft.voiceTranscript = text);
      voice.text = text;
      setState(
        () =>
            notice =
                uiText(context, 'Server transcript received. Review and edit it before sharing it with AI.', 'குரல் உரை பெறப்பட்டது. AI உடன் பகிர்வதற்கு முன் சரிபார்த்துத் திருத்தவும்.'),
      );
    } catch (e) {
      if (currentOperation()) {
        setState(
          () =>
              notice =
                  isExternalAiConsentError(e)
                      ? externalAiConsentMessage
                      : uiText(context, 'Transcription failed: $e', 'குரலை உரையாக மாற்ற முடியவில்லை: $e'),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openAiReview(StudioController c) async {
    if (busy || c.draft.approved || c.saving) return;

    final d = c.draft;
    final generation = authSession.generation;
    final projectId = widget.projectId;
    final revision = c.localRevision;
    if ([
      d.typedBrief ?? d.idea,
      d.voiceTranscript,
      ...d.sourceTexts.values,
    ].every((text) => text.trim().isEmpty)) {
      setState(() => notice = uiText(context, 'Add source text before opening AI review.', 'AI மதிப்பாய்வைத் திறப்பதற்கு முன் மூல உரையைச் சேர்க்கவும்.'));
      return;
    }
    setState(() => busy = true);
    try {
      final saved = await c.save(
        ref.read(apiClientProvider),
        publishReviewSources: true,
      );

      if (!mounted ||
          authSession.generation != generation ||
          widget.projectId != projectId ||
          !identical(c.draft, d) ||
          c.localRevision != revision) {
        return;
      }
      if (!saved) {
        setState(
          () =>
              notice =
                  uiText(context, 'Source review could not be opened. Check the draft save error.', 'மூல மதிப்பாய்வைத் திறக்க முடியவில்லை. வரைவு சேமிப்புப் பிழையைச் சரிபார்க்கவும்.'),
        );
        return;
      }
      ref.invalidate(workspaceProvider(widget.projectId));
      context.go('/projects/${widget.projectId}/sources');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> record() async {
    setState(() => voiceBusy = true);
    try {
      if (recording) {
        audio = await recorder.stop();
        if (mounted) {
          setState(() {
            recording = false;
            paused = false;
          });
        }
      } else {
        await recorder.start();
        if (mounted) {
          setState(() => recording = true);
        } else {
          recorder.cancel();
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          notice = '$e';
          recording = false;
        });
      }
    } finally {
      if (mounted) setState(() => voiceBusy = false);
    }
  }

  Future<void> dictate(StudioController c) async {
    if (dictating) {
      dictation.stop();
      return;
    }
    if (!dictation.supported) {
      setState(
        () =>
            notice =
                uiText(context, 'Browser speech recognition unavailable. Record audio and enter the transcript manually.', 'உலாவியின் குரல் அறிதல் வசதி கிடைக்கவில்லை. ஒலியைப் பதிவு செய்து உரையைக் கைமுறையாக உள்ளிடவும்.'),
      );
      return;
    }
    final originalDraft = c.draft;
    final generation = authSession.generation;
    final originalLanguage = language;

    if (originalDraft.approved) return;

    final ok = await confirmAction(
      context,
      uiText(context, 'Use browser speech recognition?', 'உலாவியின் குரல் அறிதல் சேவையைப் பயன்படுத்தவா?'),
      uiText(context, 'Your browser may send microphone audio to its speech service. Continue only if you consent.', 'உங்கள் உலாவி ஒலிவாங்கியின் பதிவை அதன் குரல் சேவைக்கு அனுப்பலாம். நீங்கள் சம்மதித்தால் மட்டுமே தொடரவும்.'),
    );
    if (!ok ||
        !mounted ||
        authSession.generation != generation ||
        !identical(c.draft, originalDraft) ||
        c.draft.approved ||
        language != originalLanguage) {
      return;
    }

    setState(() => dictating = true);
    dictation.start(
      language,
      (text) {
        if (!mounted) return;

        if (authSession.generation != generation ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved ||
            language != originalLanguage) {
          dictation.cancel();
          setState(() => dictating = false);
          return;
        }
        voice.text = '${voice.text} $text'.trim();
        c.change(() => c.draft.voiceTranscript = voice.text);
      },
      () {
        if (mounted) setState(() => dictating = false);
      },
      (error) {
        if (mounted) setState(() => notice = error);
      },
    );
  }

  Future<void> analyze(StudioController c) async {
    if (busy || c.draft.approved || c.saving) return;
    final d = c.draft;
    final generation = authSession.generation;
    final projectId = widget.projectId;

    bool currentPreparation() =>
        mounted &&
        widget.projectId == projectId &&
        authSession.generation == generation &&
        identical(c.draft, d) &&
        !d.approved;
    final parts =
        [
          d.typedBrief ?? d.idea,
          d.voiceTranscript,
          ...d.sourceTexts.values,
        ].map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();
    if (parts.isEmpty) {
      setState(
        () => notice = uiText(context, 'Add your idea, transcript or document text first.', 'முதலில் உங்கள் யோசனை, குரல் உரை அல்லது ஆவண உரையைச் சேர்க்கவும்.'),
      );
      return;
    }
    if (d.sourceNames.any((n) => (d.sourceTexts[n] ?? '').trim().isEmpty)) {
      setState(
        () =>
            notice =
                uiText(context, 'Some documents have no extracted text. Add the text or remove those documents before continuing.', 'சில ஆவணங்களில் பிரித்தெடுக்கப்பட்ட உரை இல்லை. தொடர்வதற்கு முன் உரையைச் சேர்க்கவும் அல்லது அந்த ஆவணங்களை நீக்கவும்.'),
      );
      return;
    }
    if (audio != null && d.voiceTranscript.trim().isEmpty) {
      setState(
        () =>
            notice =
                uiText(context, 'Review and enter a transcript for the recording before analysis.', 'பகுப்பாய்வுக்கு முன் ஒலிப்பதிவைச் சரிபார்த்து அதன் உரையை உள்ளிடவும்.'),
      );
      return;
    }
    final combined = parts
        .where((p) => !parts.any((other) => other != p && other.contains(p)))
        .join('\n\n');
    final audiencePhase = uiText(context, 'Finding relevant audience suggestions', 'பொருத்தமான பயனர் குழுக்கள் கண்டறியப்படுகின்றன');
    final screensPhase = uiText(context, 'Preparing suggested screens', 'பரிந்துரைக்கப்பட்ட திரைகள் தயாரிக்கப்படுகின்றன');
    final savingPhase = uiText(context, 'Saving source context and suggestions', 'மூலத் தகவல்களும் பரிந்துரைகளும் சேமிக்கப்படுகின்றன');
    final readyPhase = uiText(context, 'Project context ready', 'திட்டத் தகவல்கள் தயாராக உள்ளன');
    final progress = ValueNotifier<double>(0);
    final phase = ValueNotifier<String>(uiText(context, 'Reading source text', 'மூல உரை வாசிக்கப்படுகிறது'));
    setState(() => busy = true);
    final navigator = Navigator.of(context, rootNavigator: true);
    final progressRoute = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text(
                isLocalDemo
                    ? uiText(context, 'Preparing your project', 'உங்கள் திட்டம் தயாரிக்கப்படுகிறது')
                    : uiText(context, 'Preparing project inputs', 'திட்ட உள்ளீடுகள் தயாரிக்கப்படுகின்றன'),
              ),
              content: SizedBox(
                width: 330,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ValueListenableBuilder<double>(
                      valueListenable: progress,
                      builder:
                          (context, p, _) => SizedBox(
                            width: 120,
                            height: 120,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox.expand(
                                  child: CircularProgressIndicator(
                                    value: p,
                                    strokeWidth: 9,
                                  ),
                                ),
                                Text(
                                  '${(p * 100).round()}%',
                                  style: const TextStyle(
                                    fontSize: 25,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                    ),
                    const SizedBox(height: 15),
                    ValueListenableBuilder<String>(
                      valueListenable: phase,
                      builder:
                          (context, s, _) =>
                              Text(s, textAlign: TextAlign.center),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      uiText(context, 'Local rules-based suggestions; AI analysis requires a configured provider.', 'உள்ளூர் விதிகளின் அடிப்படையிலான பரிந்துரைகள். AI பகுப்பாய்வுக்கு அமைக்கப்பட்ட சேவை தேவை.'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
    navigator.push(progressRoute);
    bool saved = false;
    bool preparationFailed = false;
    try {
      await WidgetsBinding.instance.endOfFrame;
      if (!currentPreparation()) return;
      c.change(() {
        d.typedBrief ??= d.idea;
        d.idea = combined;
      });
      progress.value = .25;
      phase.value = audiencePhase;
      await WidgetsBinding.instance.endOfFrame;
      if (!currentPreparation()) return;
      final audience = audienceSuggestions(d);
      progress.value = .50;
      phase.value = screensPhase;
      await WidgetsBinding.instance.endOfFrame;
      if (!currentPreparation()) return;
      final screens = suggestScreensForDraft(d);
      progress.value = .75;
      phase.value = savingPhase;
      await WidgetsBinding.instance.endOfFrame;
      if (!currentPreparation()) return;
      c.change(() {
        if (d.audiences.isEmpty && d.audience.trim().isEmpty) {
          d.audiences.addAll(audience.take(3));
          d.audience = d.audiences.join(', ');
        }
        if (d.screens.isEmpty) {
          for (final name in screens.take(6)) {
            d.screens.add(
              StudioScreen(id: c.newId(), name: name, features: []),
            );
          }
        }
      });
      // Screen and feature suggestions are derived from the combined context in Step 2.
      saved = await c.save(ref.read(apiClientProvider));
      if (!currentPreparation()) return;
      if (saved) {
        progress.value = 1;
        phase.value = readyPhase;
        await WidgetsBinding.instance.endOfFrame;
      if (!currentPreparation()) return;
      }
    } catch (e) {
      preparationFailed = true;
      if (currentPreparation()) setState(() => notice = uiText(context, 'Preparation failed: $e', 'தயாரிப்பு தோல்வியடைந்தது: $e'));
    } finally {
      if (navigator.mounted && progressRoute.isActive) {
        navigator.removeRoute(progressRoute);
      }

      await progressRoute.completed;

      progress.dispose();
      phase.dispose();

      if (mounted) {
        setState(() => busy = false);
      }
    }
    if (mounted && currentPreparation() && saved) {
      context.go('/projects/${widget.projectId}/studio/1');
    } else if (currentPreparation() && !preparationFailed) {
      setState(() => notice = uiText(context, 'Unable to save project. Please retry.', 'திட்டத்தைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யவும்.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = studioFor(widget.projectId);
    return StudioShell(
      projectId: widget.projectId,
      title: uiText(context, 'Idea & sources', 'யோசனையும் மூலங்களும்'),
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          if (c.loading || !c.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = c.draft;
          final editable = !d.approved && !c.saving;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(
                uiText(context, 'Tell us about your idea', 'உங்கள் யோசனையைப் பற்றிச் சொல்லுங்கள்'),
                subtitle: uiText(context, 'Use one or combine several input methods.', 'ஒன்று அல்லது பல உள்ளீட்டு முறைகளைப் பயன்படுத்தவும்.'),
              ),
              const SizedBox(height: 16),
              studioCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        for (final item in [
                          ('Type', Icons.keyboard_outlined),
                          ('Voice', Icons.mic_none),
                          ('Documents', Icons.upload_file_outlined),
                        ])
                          ChoiceChip(
                            avatar: Icon(item.$2, color: violet),
                            label: Text(uiText(context, item.$1, switch (item.$1) { 'Type' => 'எழுத்து', 'Voice' => 'குரல்', _ => 'ஆவணங்கள்' })),
                            selected: mode == item.$1,
                            onSelected: (_) => setState(() => mode = item.$1),
                          ),
                      ],
                    ),
                    const Divider(height: 28),
                    if (mode == 'Type')
                      TextFormField(
                        key: ValueKey('idea-${widget.projectId}'),
                        initialValue: d.typedBrief ?? d.idea,
                        enabled: editable,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: uiText(context, 'Project brief', 'திட்டச் சுருக்கம்'),
                          hintText: uiText(context, 'Describe your requirements...', 'உங்கள் தேவைகளை விவரிக்கவும்...'),
                        ),
                        onChanged:
                            (v) => c.change(() {
                              d.typedBrief = v;
                              d.idea = v;
                            }),
                      ),
                    if (mode == 'Voice') ...[
                      heading(
                        uiText(context, 'Voice input', 'குரல் உள்ளீடு'),
                        subtitle:
                            uiText(context, 'Record and play back audio, or use supported browser dictation.', 'ஒலியைப் பதிவு செய்து இயக்கவும் அல்லது ஆதரிக்கப்படும் குரல் உள்ளீட்டைப் பயன்படுத்தவும்.'),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<String>(
                        initialValue: language,
                        items: const [
                          DropdownMenuItem(
                            value: 'en-US',
                            child: Text('English'),
                          ),
                          DropdownMenuItem(
                            value: 'ta-LK',
                            child: Text('Tamil'),
                          ),
                        ],
                        onChanged: !editable || !editable || busy || recording || dictating || voiceBusy
                            ? null
                            : (v) => setState(() => language = v!),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: !editable || busy || voiceBusy || dictating ? null : record,
                            icon: Icon(recording ? Icons.stop : Icons.mic),
                            label: Text(
                              recording ? uiText(context, 'Stop recording', 'பதிவை நிறுத்து') : uiText(context, 'Record audio', 'ஒலியைப் பதிவு செய்'),
                            ),
                          ),
                          if (recording)
                            OutlinedButton.icon(
                              onPressed: () {
                                if (paused) {
                                  recorder.resume();
                                } else {
                                  recorder.pause();
                                }
                                setState(() => paused = !paused);
                              },
                              icon: Icon(
                                paused ? Icons.play_arrow : Icons.pause,
                              ),
                              label: Text(paused ? uiText(context, 'Resume', 'தொடர்') : uiText(context, 'Pause', 'இடைநிறுத்து')),
                            ),
                          if (audio != null)
                            OutlinedButton.icon(
                              onPressed:
                                  recording
                                      ? null
                                      : () => recorder.play(audio!.bytes),
                              icon: const Icon(Icons.play_arrow),
                              label: Text(uiText(context, 'Play recording', 'பதிவை இயக்கு')),
                            ),
                          OutlinedButton.icon(
                            onPressed: !editable || busy || voiceBusy || recording ? null : () => dictate(c),
                            icon: const Icon(Icons.record_voice_over),
                            label: Text(
                              dictating ? uiText(context, 'Stop dictation', 'குரல் உள்ளீட்டை நிறுத்து') : uiText(context, 'Dictate', 'குரல் உள்ளீடு'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: voice,
                        enabled: editable,
                        maxLines: 5,
                        decoration: InputDecoration(
                          labelText: uiText(context, 'Editable transcript', 'திருத்தக்கூடிய குரல் உரை'),
                        ),
                        onChanged: (v) => c.change(() => d.voiceTranscript = v),
                      ),
                      Text(
                        uiText(context, 'Audio is temporary. Dictation depends on browser and language support.', 'ஒலிப்பதிவு தற்காலிகமானது. குரல் உள்ளீடு உலாவி மற்றும் மொழி ஆதரவைப் பொறுத்தது.'),
                        style: const TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                    if (mode == 'Documents') ...[
                      heading(
                        uiText(context, 'Documents', 'ஆவணங்கள்'),
                        subtitle: uiText(context, 'PDF, DOCX and TXT · 5 MB per file', 'PDF, DOCX மற்றும் TXT · கோப்புக்கு 5 MB'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: !editable || busy ? null : () => upload(c),
                        icon: const Icon(Icons.upload_file),
                        label: Text(uiText(context, 'Upload document', 'ஆவணத்தைப் பதிவேற்று')),
                      ),
                      for (final name in List<String>.of(d.sourceNames))
                        ListTile(
                          title: Text(name),
                          subtitle: Text(
                            d.sourceTexts.containsKey(name)
                                ? uiText(context, 'Text available', 'உரை கிடைக்கிறது')
                                : uiText(context, 'Text required for analysis', 'பகுப்பாய்வுக்கு உரை தேவை'),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              TextButton(
                                onPressed: !editable ? null : () async {
                                  final generation = authSession.generation;
                                  final originalText = d.sourceTexts[name];
                                  final originalId = d.documentIds[name];

                                  if (d.approved || !d.sourceNames.contains(name)) {
                                    return;
                                  }

                                  final value = await _editIntakeDocument(
                                    context,
                                    title: uiText(context, 'Review or add extracted text', 'பிரித்தெடுத்த உரையைப் பார் அல்லது சேர்'),
                                    initial: originalText ?? '',
                                    lines: 10,
                                  );

                                  if (!mounted ||
                                      value == null ||
                                      authSession.generation != generation ||
                                      !identical(c.draft, d) ||
                                      d.approved ||
                                      !d.sourceNames.contains(name) ||
                                      d.documentIds[name] != originalId ||
                                      d.sourceTexts[name] != originalText) {
                                    return;
                                  }

                                  c.change(() => d.sourceTexts[name] = value);
                                },
                                child: Text(uiText(context, 'View / edit text', 'உரையைப் பார் / திருத்து')),
                              ),
                              IconButton(
                                onPressed:
                                    !editable || busy ? null : () => c.change(() {
                                      d.sourceNames.remove(name);
                                      d.sourceTexts.remove(name);
                                      d.documentIds.remove(name);
                                    }),
                                icon: const Icon(Icons.delete_outline),
                              ),
                            ],
                          ),
                        ),
                    ],
                    if (!isLocalDemo &&
                        mode == 'Voice' &&
                        audio != null &&
                        !recording)
                      OutlinedButton(
                        onPressed:
                            !editable || busy || dictating || voiceBusy
                                ? null
                                : () => transcribe(c),
                        child: Text(uiText(context, 'Transcribe with server', 'பின்தளம் மூலம் உரையாக மாற்று')),
                      ),
                    if (!isLocalDemo && mode == 'Documents')
                      for (final name in d.sourceNames.where(
                        (name) =>
                            d.documentIds.containsKey(name) &&
                            !d.sourceTexts.containsKey(name),
                      )) ...[
                        TextButton(
                          onPressed: !editable || busy ? null : () => parseDocument(c, name),
                          child: Text(uiText(context, 'Retry server extraction: $name', 'உரை பிரித்தெடுத்தலை மீண்டும் முயற்சி செய்: $name')),
                        ),
                        if (name.toLowerCase().endsWith('.pdf'))
                          TextButton(
                            onPressed:
                                !editable || busy
                                    ? null
                                    : () =>
                                        parseDocument(c, name, useOcr: true),
                            child: Text(uiText(context, 'Use external OCR: $name', 'வெளிப்புற OCR பயன்படுத்து: $name')),
                          ),
                      ],
                    if (busy) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 6),
                      Text(
                        uiText(context, 'Processing source data...', 'மூலத் தரவு செயலாக்கப்படுகிறது...'),
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                    if (!isLocalDemo) ExternalAiPolicyButton(disabled: busy),
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          notice!,
                          style: const TextStyle(color: muted),
                        ),
                      ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 7,
                      children: [
                        studioTag(
                          d.idea.trim().isEmpty
                              ? uiText(context, 'No typed brief', 'திட்டச் சுருக்கம் இல்லை')
                              : uiText(context, 'Typed brief', 'திட்டச் சுருக்கம்'),
                        ),
                        studioTag(
                          d.voiceTranscript.isEmpty
                              ? uiText(context, 'No transcript', 'குரல் உரை இல்லை')
                              : uiText(context, 'Transcript added', 'குரல் உரை சேர்க்கப்பட்டது'),
                        ),
                        studioTag(uiText(context, '${d.sourceNames.length} documents', '${d.sourceNames.length} ஆவணங்கள்')),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => context.go('/projects'),
                          child: Text(uiText(context, 'Back to projects', 'திட்டங்களுக்குத் திரும்பு')),
                        ),
                        if (!isLocalDemo)
                          OutlinedButton(
                            onPressed:
                                !editable || busy || recording || dictating || voiceBusy
                                    ? null
                                    : () => openAiReview(c),
                            child: Text(uiText(context, 'Save and open AI source review', 'சேமித்து AI மூல மதிப்பாய்வைத் திற')),
                          ),
                        FilledButton.icon(
                          onPressed:
                              !editable || busy || recording || dictating || voiceBusy
                                  ? null
                                  : () => analyze(c),
                          icon: const Icon(Icons.auto_awesome),
                          label: Text(uiText(context, 'Prepare & Continue', 'தயாரித்து தொடரவும்')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

Future<String?> _editIntakeDocument(
  BuildContext context, {
  required String title,
  String initial = '',
  int lines = 10,
}) {
  var editedText = initial;

  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 430,
        child: TextFormField(
          initialValue: initial,
          autofocus: true,
          maxLines: lines,
          onChanged: (value) => editedText = value,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: Text(
            uiText(dialogContext, 'Cancel', 'ரத்து செய்'),
          ),
        ),
        FilledButton(
          onPressed: () {
            final value = editedText.trim();

            if (value.isNotEmpty) {
              Navigator.pop(dialogContext, value);
            }
          },
          child: Text(
            uiText(dialogContext, 'Save', 'சேமி'),
          ),
        ),
      ],
    ),
  );
}
