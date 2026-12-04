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

    if (_unresolvedSubmission) {
      _update(
        () =>
            status =
                'A previous AI submission has no confirmed receipt. '
                'Do not submit again until its status is resolved.',
      );
      return;
    }
    if (jobId == null && !consent) return;
    _update(() {
      busy = true;
      status = 'Preparing authenticated request…';
    });
    try {
      final repo = StudioAiRepository(ref.read(apiClientProvider), c.projectId);
      if (jobId == null) {
        if (!recovery.beginSubmission()) {
          _update(
            () => status = 'A submission is in progress for this project.',
          );
          return;
        }
        try {
          if (requestContext == null) {
            final originalDraft = c.draft;
            final originalRevision = c.localRevision;
            final originalStep = widget.step;
            final confirmed = await repo.confirmedRequirements();

            if (!_current(c, generation) || !c.canUseServerAi) {
              return;
            }

            if (!identical(c.draft, originalDraft) ||
                c.localRevision != originalRevision ||
                widget.step != originalStep ||
                c.saving) {
              _update(
                () =>
                    status =
                        'Project context changed. Review the latest draft before requesting AI suggestions.',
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
                () =>
                    status =
                        'Project context exceeds the provider limit. Shorten the project brief or prompt.',
              );
              return;
            }
            requestContext = text;
            requestKey = const Uuid().v4();
          }
          final submittedKey = requestKey!;
          final submittedContext = requestContext!;
          if (!recovery.rememberPendingKey(submittedKey)) {
            _update(
              () =>
                  status =
                      'Unable to protect the request identity. No new AI request was sent.',
            );
            return;
          }

          final receipt = await repo.submitBuilder(
            submittedContext,
            submittedKey,
          );
          repo.ensureSession();
          final stored = recovery.acknowledgePending(submittedKey, receipt.id);
          if (!_current(c, generation)) return;
          if (!stored) {
            _update(() {
              jobId = receipt.id;
              status =
                  'Job received, but recovery storage could not be confirmed. Keep this page open and resume the job.';
            });
            return;
          }
          if (!_current(c, generation)) return;
          jobId = receipt.id;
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
                () =>
                    status =
                        'Draft changed while AI was running. Resume the saved job to review its suggestions.',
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
              () =>
                  status =
                      'Received ${additions.length} suggestions. Review before saving.',
            );
          } else {
            recovery.clear(id);
          }
          jobId = null;
          requestKey = null;
          requestContext = null;
          return;
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      if (_current(c, generation)) {
        _update(
          () =>
              status =
                  'Job still pending. Resume the same job to check its status.',
        );
      }
    } catch (e) {
      if (_current(c, generation)) {
        if (e is ApiException && e.statusCode == 404 && jobId != null) {
          recovery.clear(jobId!);
          jobId = null;
          requestKey = null;
          requestContext = null;
        }
        _update(() => status = studioAiError(e));
      }
    } finally {
      if (_current(c, generation)) _update(() => busy = false);
    }
  }
}
