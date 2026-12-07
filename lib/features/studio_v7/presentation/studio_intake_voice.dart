part of 'studio_intake.dart';

extension _IntakePart2 on _StudioIntakePageState {
  Future<void> transcribe(StudioController c) async {
    final recording = audio;
    if (recording == null ||
        busy ||
        c.draft.approved ||
        hasCurrentTranscription) {
      return;
    }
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
    _refreshIntake(() {
      busy = true;
      notice = null;
    });
    try {
      final consent = await confirmAction(
        context,
        uiText(context, 'Transcribe recording?', 'ஒலிப்பதிவை உரையாக மாற்றவா?'),
        uiText(
          context,
          'Your recording will be sent to the project backend for voice processing.',
          'குரல் செயலாக்கத்திற்காக உங்கள் ஒலிப்பதிவு திட்டத்தின் பின்தளத்திற்கு அனுப்பப்படும்.',
        ),
      );
      if (!consent ||
          !mounted ||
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
      ).transcribeDraft(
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
      c.change(() {
        originalDraft.voiceTranscript = text.text;
        originalDraft.voiceTranscriptId = text.id;
        originalDraft.voiceTranscriptReviewed = false;
      });
      voice.text = text.text;
      _refreshIntake(() {
        transcribedAudio = recording;
        transcribedLanguage = originalLanguage;
        notice = uiText(
          context,
          'Server transcript received. Review and edit it before sharing it with AI.',
          'குரல் உரை பெறப்பட்டது. AI உடன் பகிர்வதற்கு முன் சரிபார்த்துத் திருத்தவும்.',
        );
      });
    } catch (e) {
      if (currentOperation()) {
        _refreshIntake(
          () =>
              notice =
                  isExternalAiConsentError(e)
                      ? externalAiConsentMessage
                      : uiText(
                        context,
                        'Transcription failed. Check the audio and try again.',
                        'குரலை உரையாக மாற்ற முடியவில்லை. ஒலிக்கோப்பை சரிபார்த்து மீண்டும் முயலவும்.',
                      ),
        );
      }
    } finally {
      if (mounted) _refreshIntake(() => busy = false);
    }
  }

  Future<void> confirmVoiceTranscript(StudioController c) async {
    final draft = c.draft;
    final id = draft.voiceTranscriptId;
    final text = draft.voiceTranscript.trim();
    if (id == null ||
        !draft.hasUnreviewedVoice ||
        text.isEmpty ||
        busy ||
        c.saving ||
        draft.approved) {
      return;
    }
    final projectId = widget.projectId;
    final generation = authSession.generation;
    final api = ref.read(apiClientProvider);
    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        authSession.generation == generation &&
        identical(c.draft, draft) &&
        draft.voiceTranscriptId == id &&
        draft.voiceTranscript.trim() == text &&
        !draft.approved;

    _refreshIntake(() => busy = true);
    try {
      await StudioInputRepository(api).confirmTranscript(projectId, id, text);
      if (!current()) return;
      c.change(() {
        draft.voiceTranscript = text;
        draft.voiceTranscriptReviewed = true;
      });
      voice.text = text;
      final saved = await c.save(api);
      if (!current()) return;
      _refreshIntake(() {
        notice =
            saved
                ? uiText(
                  context,
                  'Transcript confirmed.',
                  'குரல் உரை உறுதிசெய்யப்பட்டது.',
                )
                : uiText(
                  context,
                  'Transcript confirmed. Retry saving the project before leaving.',
                  'குரல் உரை உறுதிசெய்யப்பட்டது. வெளியேறும் முன் திட்டத்தை மீண்டும் சேமிக்கவும்.',
                );
      });
    } catch (_) {
      if (!current()) return;
      _refreshIntake(() {
        notice = uiText(
          context,
          'Transcript could not be confirmed. Retry or reopen the project.',
          'குரல் உரையை உறுதிசெய்ய முடியவில்லை. மீண்டும் முயலவும் அல்லது திட்டத்தை மீண்டும் திறக்கவும்.',
        );
      });
    } finally {
      if (mounted) _refreshIntake(() => busy = false);
    }
  }

  void cancelRecording() {
    if (!recording || voiceBusy) return;
    recorder.cancel();
    _refreshIntake(() {
      recording = false;
      paused = false;
      notice = uiText(
        context,
        'Recording cancelled.',
        'ஒலிப்பதிவு ரத்து செய்யப்பட்டது.',
      );
    });
  }

  Future<void> _playSelectedAudio(StudioController c) async {
    final selected = audio;
    if (selected == null || recording || dictating || voiceBusy || busy) {
      return;
    }

    final generation = authSession.generation;
    final projectId = widget.projectId;

    final mimeType = switch (selected.name.split('.').last.toLowerCase()) {
      'wav' => 'audio/wav',
      'mp3' => 'audio/mpeg',
      'm4a' || 'mp4' => 'audio/mp4',
      _ => 'audio/webm',
    };

    _refreshIntake(() => voiceBusy = true);

    try {
      await recorder.play(selected.bytes, mimeType: mimeType);
    } catch (_) {
      if (mounted &&
          widget.projectId == projectId &&
          authSession.generation == generation &&
          identical(studioFor(projectId), c)) {
        _refreshIntake(
          () =>
              notice = uiText(
                context,
                'Unable to play this audio file.',
                'இந்த ஒலிக்கோப்பை இயக்க முடியவில்லை.',
              ),
        );
      }
    } finally {
      if (mounted) {
        _refreshIntake(() => voiceBusy = false);
      }
    }
  }

  Future<void> record() async {
    if (voiceBusy || dictating) return;

    final projectId = widget.projectId;
    final c = studioFor(projectId);
    final draft = c.draft;
    final generation = authSession.generation;
    final stopping = recording;

    if (!stopping && (busy || c.saving || draft.approved)) {
      return;
    }

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        authSession.generation == generation &&
        identical(studioFor(projectId), c) &&
        identical(c.draft, draft);

    _refreshIntake(() => voiceBusy = true);

    try {
      if (stopping) {
        final result = await recorder.stop();

        if (!current() || draft.approved) {
          return;
        }

        _refreshIntake(() {
          audio = result;
          notice = uiText(
            context,
            'Recording ready for review.',
            'ஒலிப்பதிவு மதிப்பாய்வுக்குத் தயாராக உள்ளது.',
          );
        });
      } else {
        recorder.stopPlayback();
        await recorder.start();

        if (!current() || draft.approved || c.saving) {
          recorder.cancel();
          return;
        }

        _refreshIntake(() {
          recording = true;
          paused = false;
          notice = null;
        });
      }
    } catch (_) {
      recorder.cancel();

      if (current()) {
        _refreshIntake(() {
          recording = false;
          paused = false;
          notice = uiText(
            context,
            'Recording failed. Check microphone permissions.',
            'ஒலிப்பதிவு தோல்வியடைந்தது. ஒலிவாங்கி அனுமதியைச் சரிபார்க்கவும்.',
          );
        });
      }
    } finally {
      if (mounted) {
        _refreshIntake(() {
          voiceBusy = false;

          if (stopping || !current()) {
            recording = false;
            paused = false;
          }
        });
      }
    }
  }

  Future<void> dictate(StudioController c) async {
    if (dictating) {
      dictation.stop();
      return;
    }
    if (!dictation.supported) {
      _refreshIntake(
        () =>
            notice = uiText(
              context,
              'Browser speech recognition unavailable. Record audio and enter the transcript manually.',
              'உலாவியின் குரல் அறிதல் வசதி கிடைக்கவில்லை. ஒலியைப் பதிவு செய்து உரையைக் கைமுறையாக உள்ளிடவும்.',
            ),
      );
      return;
    }
    final originalDraft = c.draft;
    final generation = authSession.generation;
    final originalLanguage = language;

    if (originalDraft.approved) return;

    final ok = await confirmAction(
      context,
      uiText(
        context,
        'Use browser speech recognition?',
        'உலாவியின் குரல் அறிதல் சேவையைப் பயன்படுத்தவா?',
      ),
      uiText(
        context,
        'Your browser may send microphone audio to its speech service. Continue only if you consent.',
        'உங்கள் உலாவி ஒலிவாங்கியின் பதிவை அதன் குரல் சேவைக்கு அனுப்பலாம். நீங்கள் சம்மதித்தால் மட்டுமே தொடரவும்.',
      ),
    );
    if (!ok ||
        !mounted ||
        authSession.generation != generation ||
        !identical(c.draft, originalDraft) ||
        c.draft.approved ||
        language != originalLanguage) {
      return;
    }

    _refreshIntake(() => dictating = true);
    dictation.start(
      language,
      (text) {
        if (!mounted) return;

        if (authSession.generation != generation ||
            !identical(c.draft, originalDraft) ||
            c.draft.approved ||
            language != originalLanguage) {
          dictation.cancel();
          _refreshIntake(() => dictating = false);
          return;
        }
        voice.text = '${voice.text} $text'.trim();
        c.change(() => c.draft.voiceTranscript = voice.text);
      },
      () {
        if (mounted) _refreshIntake(() => dictating = false);
      },
      (error) {
        if (mounted) _refreshIntake(() => notice = error);
      },
    );
  }
}
