import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../data/studio_job_recovery.dart';
import '../../projects/application/projects_providers.dart';
import '../data/studio_ai_repository.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import '../../privacy/presentation/external_ai_policy_dialog.dart';

part 'studio_ai_prompt_view.dart';

/// Structured server suggestions are never silently applied.
class StudioAiPrompt extends ConsumerStatefulWidget {
  const StudioAiPrompt({super.key, required this.controller, this.step = 2});
  final StudioController controller;
  final int step;
  @override
  ConsumerState<StudioAiPrompt> createState() => _StudioAiPromptState();
}

class _StudioAiPromptState extends ConsumerState<StudioAiPrompt> {
  bool consent = false;
  bool busy = false;
  bool cancelling = false;
  String? status;
  String? jobId;
  String? requestKey;
  String? requestContext;

  late StudioJobRecovery _recovery;
  int _generation = authSession.generation;
  String? _completedJobId;

  @override
  void initState() {
    super.initState();
    _restoreReceipt();
  }

  @override
  void didUpdateWidget(StudioAiPrompt oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller ||
        _generation != authSession.generation) {
      _restoreReceipt();
    }
  }

  void _restoreReceipt() {
    _generation = authSession.generation;
    _recovery = StudioJobRecovery(
      authSession.browserUserId,
      widget.controller.projectId,
      _generation,
    );
    jobId = _recovery.read();
    requestKey = null;
    requestContext = null;
    _completedJobId = null;
    busy = false;
    cancelling = false;
    consent = false;
    status =
        jobId == null
            ? null
            : 'Previous AI job found. Resume to retrieve its status and suggestions.';
  }

  bool _current(StudioController controller, int generation) =>
      mounted &&
      identical(widget.controller, controller) &&
      generation == authSession.generation;

  void _update(VoidCallback action) => setState(action);

  @override
  Widget build(BuildContext context) => _buildPrompt(context);

  Future<void> _save() async {
    if (busy || !widget.controller.canUseServerAi) return;
    final controller = widget.controller;
    final generation = _generation;
    final job = _completedJobId;
    final recovery = _recovery;
    setState(() => busy = true);
    try {
      final ok = await controller.save(ref.read(apiClientProvider));
      if (ok && job != null && generation == authSession.generation) {
        recovery.clear(job);
      }
      if (!_current(controller, generation)) return;
      if (ok) _completedJobId = null;
      setState(
        () =>
            status =
                ok
                    ? 'Reviewed suggestions saved.'
                    : 'Save failed; review draft status.',
      );
    } finally {
      if (_current(controller, generation)) setState(() => busy = false);
    }
  }

  Future<void> _submit() async {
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
    if (jobId == null && !consent) return;
    setState(() {
      busy = true;
      status = 'Preparing authenticated request…';
    });
    try {
      final repo = StudioAiRepository(ref.read(apiClientProvider), c.projectId);
      if (jobId == null) {
        if (!recovery.beginSubmission()) {
          setState(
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
              setState(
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
              setState(
                () =>
                    status =
                        'Project context exceeds the provider limit. Shorten the project brief or prompt.',
              );
              return;
            }
            requestContext = text;
            requestKey = const Uuid().v4();
          }
          final receipt = await repo.submitBuilder(
            requestContext!,
            requestKey!,
          );
          repo.ensureSession();
          recovery.remember(receipt.id);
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
        setState(() => status = 'Gemini builder job: ${job.state}.');
        if (job.terminal) {
          if (job.state == 'completed') {
            if (!identical(c.draft, submittedDraft) ||
                c.localRevision != submittedRevision ||
                widget.step != submittedStep ||
                c.saving) {
              setState(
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
            setState(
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
        setState(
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
        setState(() => status = studioAiError(e));
      }
    } finally {
      if (_current(c, generation)) setState(() => busy = false);
    }
  }

  Future<void> _cancel() async {
    final id = jobId;
    final c = widget.controller;
    final generation = _generation;
    final recovery = _recovery;
    if (id == null || cancelling || c.saving || !c.canUseServerAi) return;
    setState(() => cancelling = true);
    try {
      final repo = StudioAiRepository(ref.read(apiClientProvider), c.projectId);
      final job = await repo.job(id, cancel: true);
      if (job.state == 'cancelled' && generation == authSession.generation) {
        recovery.clear(id);
      }
      if (!_current(c, generation) || jobId != id) return;
      setState(() {
        status =
            job.state == 'cancelled'
                ? 'Job cancelled.'
                : 'Cancellation requested; check job status.';
        if (job.state == 'cancelled') {
          jobId = null;
          requestKey = null;
          requestContext = null;
        }
      });
    } catch (e) {
      if (_current(c, generation)) setState(() => status = studioAiError(e));
    } finally {
      if (_current(c, generation)) setState(() => cancelling = false);
    }
  }
}
