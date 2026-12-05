part of 'studio_ai_prompt.dart';

extension _StudioAiSubmission on _StudioAiPromptState {
  Future<void> _submitRequest() async {
    final c = widget.controller;
    if (!c.canUseServerAi ||
        c.saving ||
        busy ||
        cancelling ||
        _completedJobId != null) {
      return;
    }
    final generation = _generation;
    final submittedDraft = c.draft;
    final submittedRevision = c.localRevision;
    final submittedStep = widget.step;
    final recovery = _recovery;
    jobId ??= recovery.read();
    requestKey ??= recovery.readPendingKey();

    if (jobId == null && requestKey == null && !consent) return;
    _update(() {
      busy = true;
      status = 'Preparing authenticated request…';
    });
    try {
      final repo = StudioAiRepository(ref.read(apiClientProvider), c.projectId);
      if (jobId == null) {
        if (!recovery.beginSubmission()) {
          _update(
            () => status = _receiptText(
              'A submission or receipt check is in progress for this project.',
              'இந்தத் திட்டத்தில் கோரிக்கை அல்லது ரசீது சரிபார்ப்பு நடைபெறுகிறது.',
            ),
          );
          return;
        }
        try {
          final pending = requestKey;
          if (pending != null) {
            final receipt = await repo.recoverBuilderReceipt(pending);
            if (receipt == null) {
              if (_current(c, generation)) {
                _update(
                  () => status = _receiptText(
                    'No receipt yet. The request may still be processing. Check again later.',
                    'ரசீது இன்னும் கிடைக்கவில்லை. கோரிக்கை செயலாக்கத்தில் இருக்கலாம். பிறகு மீண்டும் சரிபார்க்கவும்.',
                  ),
                );
              }
              return;
            }
            if (!_acceptReceipt(recovery, pending, receipt, c, generation)) {
              return;
            }
          } else {
            final confirmed = await repo.confirmedRequirements();
            if (!_current(c, generation) || !c.canUseServerAi) return;
            if (!identical(c.draft, submittedDraft) ||
                c.localRevision != submittedRevision ||
                widget.step != submittedStep ||
                c.saving) {
              _update(
                () => status = 'Project context changed. Review the latest draft before requesting AI suggestions.',
              );
              return;
            }
            final d = c.draft;
            final text =
                'Studio step: ${widget.step}\nProject: ${d.name}\nCategory: ${d.category}\n'
                'Platform: ${d.targets.join(", ")}\nAudience: ${d.audiences.join(", ")}\n'
                'Request: ${d.aiPrompt}\nConfirmed requirements:\n${confirmed.join("\n")}\n'
                'Selected screens and features: ${d.screens.map((s) => "${s.name}: ${s.features.join(", ")}").join("; ")}\n'
                'Project brief: ${d.idea}';
            if (text.length > 20000) {
              _update(
                () => status = 'Project context exceeds the provider limit. Shorten the project brief or prompt.',
              );
              return;
            }
            final key = const Uuid().v4();
            if (!recovery.rememberPendingKey(key)) {
              requestKey = recovery.readPendingKey();
              _update(
                () => status = 'Unable to protect the request identity. No new AI request was sent.',
              );
              return;
            }
            requestKey = key;
            final receipt = await repo.submitBuilder(text, key);
            if (!_acceptReceipt(recovery, key, receipt, c, generation)) return;
          }
        } finally {
          recovery.endSubmission();
        }
      }
      final id = jobId!;
      for (
        var attempt = 0;
        attempt < 120 && _current(c, generation);
        attempt++
      ) {
        final job = await repo.job(id);
        if (!_current(c, generation) || jobId != id || !c.canUseServerAi) {
          return;
        }
        _update(() => status = 'Gemini builder job: ${job.state}.');
        if (job.terminal) {
          if (job.state == 'completed') {
            if (!identical(c.draft, submittedDraft) ||
                c.localRevision != submittedRevision ||
                widget.step != submittedStep ||
                c.saving) {
              _update(
                () => status = 'Draft changed while AI was running. Resume the saved job to review its suggestions.',
              );
              return;
            }
            final additions = parseStudioBuilderSuggestions(job.result!);
            repo.ensureSession();
            c.change(() {
              final items = c.draft.aiSuggestions;
              for (final item in additions) {
                if (!items.any(
                  (e) =>
                      e['kind'] == item['kind'] && e['title'] == item['title'],
                )) {
                  items.add(item);
                }
              }
            });
            _completedJobId = id;
            _update(
              () => status =
                  'Received ${additions.length} suggestions. Review before saving.',
            );
          } else {
            recovery.clear(id);
          }
          jobId = null;
          requestKey = null;
          return;
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      if (_current(c, generation)) {
        _update(
          () => status =
              'Job still pending. Resume the same job to check its status.',
        );
      }
    } catch (e) {
      if (_current(c, generation)) {
        if (e is ApiException && e.statusCode == 404 && jobId != null) {
          recovery.clear(jobId!);
          jobId = null;
          requestKey = null;
        }
        _update(() => status = studioAiError(e));
      }
    } finally {
      if (_current(c, generation)) _update(() => busy = false);
    }
  }

  bool _acceptReceipt(
    StudioJobRecovery recovery,
    String key,
    StudioBuilderJob receipt,
    StudioController controller,
    int generation,
  ) {
    if (generation != authSession.generation) return false;
    final stored = recovery.acknowledgePending(key, receipt.id);
    if (!_current(controller, generation)) return false;
    jobId = receipt.id;
    if (stored) {
      requestKey = null;
    } else {
      _update(
        () => status = 'Job received, but recovery storage could not be confirmed. Keep this page open and resume the job.',
      );
    }
    return stored;
  }
}
