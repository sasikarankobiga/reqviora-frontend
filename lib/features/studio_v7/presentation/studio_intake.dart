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
    setState(() => busy = true);
    try {
      final file = await ref.read(sourcePickerProvider).pick();
      if (file == null || !mounted || authSession.generation != generation || !identical(c.draft, originalDraft) || c.draft.approved) return;
      if (!isLocalDemo) {
        if (c.draft.sourceNames.contains(file.name)) {
          setState(
            () =>
                notice =
                    'This filename is already listed. Rename the new file or remove the existing draft reference first.',
          );
          return;
        }
        final consent = await confirmAction(
          context,
          'Process document?',
          'The document will be uploaded to the project backend for local text extraction.',
        );
        if (!consent || !mounted ||
            authSession.generation != generation ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved) {
          return;
        }
        final repository = StudioInputRepository(ref.read(apiClientProvider));
        final id = await repository.uploadDocument(widget.projectId, file);
        if (!mounted ||
            authSession.generation != generation ||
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
                    ? 'PDF attached. Local PDF text extraction is unavailable; use Add extracted text before analysis.'
                    : 'Document text extracted. Review or edit before analysis.',
      );
    } catch (e) {
      if (mounted) setState(() => notice = 'Upload failed: $e');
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
    final originalText = originalDraft.sourceTexts[name];
    final id = originalDraft.documentIds[name];
    if (id == null || originalDraft.approved) return;
    if (useOcr) {
      final confirmed = await confirmAction(
        context,
        'Use external OCR?',
        'The PDF will be sent to the configured OCR provider for text extraction.',
      );
      if (!mounted || !confirmed || authSession.generation != generation || !identical(c.draft, originalDraft) || c.draft.approved || c.draft.documentIds[name] != id || c.draft.sourceTexts[name] != originalText) return;
    }
    setState(() => busy = true);
    try {
      final text = await StudioInputRepository(
        ref.read(apiClientProvider),
      ).parseDocument(widget.projectId, id, useOcr: useOcr);
      if (!mounted ||
          authSession.generation != generation ||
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
                    ? 'The server returned no text. OCR may be required.'
                    : 'Server text is ready to review.',
      );
    } catch (e) {
      if (mounted) {
        setState(
          () => notice = 'Document is uploaded, but extraction failed: $e',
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
    final originalLanguage = language;
    setState(() => busy = true);
    try {
      final consent = await confirmAction(
        context,
        'Transcribe recording?',
        'Your recording will be sent to the project backend for voice processing.',
      );
      if (!consent || !mounted ||
          authSession.generation != generation ||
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
          authSession.generation != generation ||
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
                'Server transcript received. Review and edit it before sharing it with AI.',
      );
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              notice =
                  isExternalAiConsentError(e)
                      ? externalAiConsentMessage
                      : 'Transcription failed: $e',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> openAiReview(StudioController c) async {
    final d = c.draft;
    if ([
      d.typedBrief ?? d.idea,
      d.voiceTranscript,
      ...d.sourceTexts.values,
    ].every((text) => text.trim().isEmpty)) {
      setState(() => notice = 'Add source text before opening AI review.');
      return;
    }
    setState(() => busy = true);
    try {
      final saved = await c.save(
        ref.read(apiClientProvider),
        publishReviewSources: true,
      );
      if (!mounted) return;
      if (!saved) {
        setState(
          () =>
              notice =
                  'Source review could not be opened. Check the draft save error.',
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
                'Browser speech recognition unavailable. Record audio and enter the transcript manually.',
      );
      return;
    }
    final ok = await confirmAction(
      context,
      'Use browser speech recognition?',
      'Your browser may send microphone audio to its speech service. Continue only if you consent.',
    );
    if (!ok || !mounted) return;
    setState(() => dictating = true);
    dictation.start(
      language,
      (text) {
        if (!mounted) return;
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
    final d = c.draft;
    final parts =
        [
          d.typedBrief ?? d.idea,
          d.voiceTranscript,
          ...d.sourceTexts.values,
        ].map((s) => s.trim()).where((s) => s.isNotEmpty).toSet();
    if (parts.isEmpty) {
      setState(
        () => notice = 'Add your idea, transcript or document text first.',
      );
      return;
    }
    if (d.sourceNames.any((n) => (d.sourceTexts[n] ?? '').trim().isEmpty)) {
      setState(
        () =>
            notice =
                'Some documents have no extracted text. Add the text or remove those documents before continuing.',
      );
      return;
    }
    if (audio != null && d.voiceTranscript.trim().isEmpty) {
      setState(
        () =>
            notice =
                'Review and enter a transcript for the recording before analysis.',
      );
      return;
    }
    final combined = parts
        .where((p) => !parts.any((other) => other != p && other.contains(p)))
        .join('\n\n');
    final progress = ValueNotifier<double>(0);
    final phase = ValueNotifier<String>('Reading source text');
    setState(() => busy = true);
    final dialog = showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (ctx) => PopScope(
            canPop: false,
            child: AlertDialog(
              title: Text(
                isLocalDemo
                    ? 'Preparing your project'
                    : 'Preparing project inputs',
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
                    const Text(
                      'Local rules-based suggestions; AI analysis requires a configured provider.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
    bool saved = false;
    try {
      await WidgetsBinding.instance.endOfFrame;
      c.change(() {
        d.typedBrief ??= d.idea;
        d.idea = combined;
      });
      progress.value = .25;
      phase.value = 'Finding relevant audience suggestions';
      await WidgetsBinding.instance.endOfFrame;
      final audience = audienceSuggestions(d);
      progress.value = .50;
      phase.value = 'Preparing suggested screens';
      await WidgetsBinding.instance.endOfFrame;
      final screens = suggestScreensForDraft(d);
      progress.value = .75;
      phase.value = 'Saving source context and suggestions';
      await WidgetsBinding.instance.endOfFrame;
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
      if (saved) {
        progress.value = 1;
        phase.value = 'Project context ready';
        await WidgetsBinding.instance.endOfFrame;
      }
    } catch (e) {
      if (mounted) setState(() => notice = 'Preparation failed: $e');
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        await dialog;
        if (mounted) setState(() => busy = false);
      }
      progress.dispose();
      phase.dispose();
    }
    if (mounted && saved) {
      context.go('/projects/${widget.projectId}/studio/1');
    } else if (mounted) {
      setState(() => notice = 'Unable to save project. Please retry.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = studioFor(widget.projectId);
    return StudioShell(
      projectId: widget.projectId,
      title: 'Idea & sources',
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          if (c.loading || !c.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = c.draft;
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
                        onChanged: (v) => setState(() => language = v!),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: voiceBusy || dictating ? null : record,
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
                            onPressed: recording ? null : () => dictate(c),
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
                        maxLines: 5,
                        decoration: InputDecoration(
                          labelText: uiText(context, 'Editable transcript', 'திருத்தக்கூடிய குரல் உரை'),
                        ),
                        onChanged: (v) => c.change(() => d.voiceTranscript = v),
                      ),
                      const Text(
                        'Audio is temporary. Dictation depends on browser and language support.',
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                    if (mode == 'Documents') ...[
                      heading(
                        'Documents',
                        subtitle: uiText(context, 'PDF, DOCX and TXT · 5 MB per file', 'PDF, DOCX மற்றும் TXT · கோப்புக்கு 5 MB'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: busy ? null : () => upload(c),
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
                                onPressed: () async {
                                  final value = await editText(
                                    context,
                                    title: 'Review or add extracted text',
                                    initial: d.sourceTexts[name] ?? '',
                                    lines: 10,
                                  );
                                  if (value != null) {
                                    c.change(() => d.sourceTexts[name] = value);
                                  }
                                },
                                child: Text(uiText(context, 'View / edit text', 'உரையைப் பார் / திருத்து')),
                              ),
                              IconButton(
                                onPressed:
                                    () => c.change(() {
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
                            busy || dictating || voiceBusy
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
                          onPressed: busy ? null : () => parseDocument(c, name),
                          child: Text('Retry server extraction: $name'),
                        ),
                        if (name.toLowerCase().endsWith('.pdf'))
                          TextButton(
                            onPressed:
                                busy
                                    ? null
                                    : () =>
                                        parseDocument(c, name, useOcr: true),
                            child: Text('Use external OCR: $name'),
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
                              ? 'No typed brief'
                              : 'Typed brief',
                        ),
                        studioTag(
                          d.voiceTranscript.isEmpty
                              ? 'No transcript'
                              : 'Transcript added',
                        ),
                        studioTag('${d.sourceNames.length} documents'),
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
                                busy || recording || dictating || voiceBusy
                                    ? null
                                    : () => openAiReview(c),
                            child: Text(uiText(context, 'Save and open AI source review', 'சேமித்து AI மூல மதிப்பாய்வைத் திற')),
                          ),
                        FilledButton.icon(
                          onPressed:
                              busy || recording || dictating || voiceBusy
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
