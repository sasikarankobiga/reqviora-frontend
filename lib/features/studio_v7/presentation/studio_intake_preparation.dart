part of 'studio_intake.dart';

extension _IntakePart3 on _StudioIntakePageState {
  bool _requiresTranscriptReview(StudioDraft draft) {
    if (!draft.hasUnreviewedVoice) return false;
    _refreshIntake(() {
      notice = uiText(
        context,
        'Confirm or remove the server transcript before continuing.',
        'தொடரும் முன் பின்தள குரல் உரையை உறுதிசெய்யவும் அல்லது நீக்கவும்.',
      );
    });
    return true;
  }

  Future<void> openAiReview(StudioController c) async {
    if (busy || c.draft.approved || c.saving) return;

    final d = c.draft;
    if (_requiresTranscriptReview(d)) return;
    final generation = authSession.generation;
    final projectId = widget.projectId;
    final revision = c.localRevision;
    if ([
      d.typedBrief ?? d.idea,
      d.voiceTranscript,
      ...d.sourceTexts.values,
    ].every((text) => text.trim().isEmpty)) {
      _refreshIntake(
        () =>
            notice = uiText(
              context,
              'Add source text before opening AI review.',
              'AI மதிப்பாய்வைத் திறப்பதற்கு முன் மூல உரையைச் சேர்க்கவும்.',
            ),
      );
      return;
    }
    _refreshIntake(() => busy = true);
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
        _refreshIntake(
          () =>
              notice = uiText(
                context,
                'Source review could not be opened. Check the draft save error.',
                'மூல மதிப்பாய்வைத் திறக்க முடியவில்லை. வரைவு சேமிப்புப் பிழையைச் சரிபார்க்கவும்.',
              ),
        );
        return;
      }
      ref.invalidate(workspaceProvider(widget.projectId));
      context.go('/projects/${widget.projectId}/sources');
    } finally {
      if (mounted) _refreshIntake(() => busy = false);
    }
  }

  Future<void> analyze(StudioController c) async {
    if (busy || c.draft.approved || c.saving) return;
    final d = c.draft;
    if (_requiresTranscriptReview(d)) return;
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
      _refreshIntake(
        () =>
            notice = uiText(
              context,
              'Add your idea, transcript or document text first.',
              'முதலில் உங்கள் யோசனை, குரல் உரை அல்லது ஆவண உரையைச் சேர்க்கவும்.',
            ),
      );
      return;
    }
    if (d.sourceNames.any((n) => (d.sourceTexts[n] ?? '').trim().isEmpty)) {
      _refreshIntake(
        () =>
            notice = uiText(
              context,
              'Some documents have no extracted text. Add the text or remove those documents before continuing.',
              'சில ஆவணங்களில் பிரித்தெடுக்கப்பட்ட உரை இல்லை. தொடர்வதற்கு முன் உரையைச் சேர்க்கவும் அல்லது அந்த ஆவணங்களை நீக்கவும்.',
            ),
      );
      return;
    }
    if (audio != null && d.voiceTranscript.trim().isEmpty) {
      _refreshIntake(
        () =>
            notice = uiText(
              context,
              'Review and enter a transcript for the recording before analysis.',
              'பகுப்பாய்வுக்கு முன் ஒலிப்பதிவைச் சரிபார்த்து அதன் உரையை உள்ளிடவும்.',
            ),
      );
      return;
    }
    final combined = parts
        .where((p) => !parts.any((other) => other != p && other.contains(p)))
        .join('\n\n');
    final audiencePhase = uiText(
      context,
      'Finding relevant audience suggestions',
      'பொருத்தமான பயனர் குழுக்கள் கண்டறியப்படுகின்றன',
    );
    final screensPhase = uiText(
      context,
      'Preparing suggested screens',
      'பரிந்துரைக்கப்பட்ட திரைகள் தயாரிக்கப்படுகின்றன',
    );
    final savingPhase = uiText(
      context,
      'Saving source context and suggestions',
      'மூலத் தகவல்களும் பரிந்துரைகளும் சேமிக்கப்படுகின்றன',
    );
    final readyPhase = uiText(
      context,
      'Project context ready',
      'திட்டத் தகவல்கள் தயாராக உள்ளன',
    );
    final progress = ValueNotifier<double>(0);
    final phase = ValueNotifier<String>(
      uiText(context, 'Reading source text', 'மூல உரை வாசிக்கப்படுகிறது'),
    );
    _refreshIntake(() => busy = true);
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
                    ? uiText(
                      context,
                      'Preparing your project',
                      'உங்கள் திட்டம் தயாரிக்கப்படுகிறது',
                    )
                    : uiText(
                      context,
                      'Preparing project inputs',
                      'திட்ட உள்ளீடுகள் தயாரிக்கப்படுகின்றன',
                    ),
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
                      uiText(
                        context,
                        'Local rules-based suggestions; AI analysis requires a configured provider.',
                        'உள்ளூர் விதிகளின் அடிப்படையிலான பரிந்துரைகள். AI பகுப்பாய்வுக்கு அமைக்கப்பட்ட சேவை தேவை.',
                      ),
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
      if (currentPreparation()) {
        _refreshIntake(
          () =>
              notice = uiText(
                context,
                'Preparation failed: $e',
                'தயாரிப்பு தோல்வியடைந்தது: $e',
              ),
        );
      }
    } finally {
      if (navigator.mounted && progressRoute.isActive) {
        navigator.removeRoute(progressRoute);
      }

      await progressRoute.completed;

      progress.dispose();
      phase.dispose();

      if (mounted) {
        _refreshIntake(() => busy = false);
      }
    }
    if (mounted && currentPreparation() && saved) {
      context.go('/projects/${widget.projectId}/studio/1');
    } else if (currentPreparation() && !preparationFailed) {
      _refreshIntake(
        () =>
            notice = uiText(
              context,
              'Unable to save project. Please retry.',
              'திட்டத்தைச் சேமிக்க முடியவில்லை. மீண்டும் முயற்சி செய்யவும்.',
            ),
      );
    }
  }
}
