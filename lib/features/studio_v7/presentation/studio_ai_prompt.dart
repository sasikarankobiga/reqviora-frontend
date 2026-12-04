import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/auth/auth_session.dart';
 Varmitha
import '../../../core/network/api_client.dart';

 develop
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
  String? recoveryKey;
  String? completedJob;

  @override
  void initState() {
    super.initState();
    recoveryKey = StudioJobRecovery.key(authSession.browserUserId, widget.controller.projectId);
    if (widget.controller.canUseServerAi) {
      jobId = StudioJobRecovery.read(recoveryKey);
      if (jobId != null) status = 'Previous AI job found. Resume to retrieve its status and suggestions.';
    }
  }

  late StudioJobRecovery _recovery;
  int _generation = authSession.generation;
  String? _completedJobId;

  @override
 Varmitha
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
    status = null;

  Widget build(BuildContext context) {
    final c = widget.controller;
    final d = c.draft;
    final disabled = !c.canUseServerAi || busy || c.saving;
    return studioCard(child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        heading('AI prompt & human review',
          subtitle: 'Gemini builder suggestions use the configured backend. Review each suggestion before saving it.'),
        const SizedBox(height: 10),
        TextFormField(
          key: ValueKey('prompt-${c.projectId}'),
          initialValue: d.aiPrompt, maxLines: 3, maxLength: 4000,
          enabled: !disabled && jobId == null && requestKey == null,
          decoration: const InputDecoration(labelText: 'Describe screens, features or design improvements'),
          onChanged: (v) => c.change(() => d.aiPrompt = v),
        ),
        Material(type: MaterialType.transparency, child: CheckboxListTile(
          contentPadding: EdgeInsets.zero, value: consent,
          title: const Text('I consent to sending project context and this prompt to the configured AI provider.'),
          onChanged: busy ? null : (v) => setState(() => consent = v ?? false),
        )),
        ExternalAiPolicyButton(disabled: busy),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(
            onPressed: disabled || (jobId == null && !consent) ? null : _submit,
            icon: Icon(busy ? Icons.hourglass_top : Icons.auto_awesome, size: 18),
            label: Text(busy ? 'Waiting for provider…' : jobId != null
                ? 'Resume job' : requestKey != null ? 'Retry submission' : 'Request AI suggestions'),
          ),
          if (jobId != null)
            OutlinedButton(onPressed: cancelling ? null : _cancel, child: const Text('Cancel job')),
          if (requestKey != null && jobId == null && !busy)
            TextButton(onPressed: () => setState(() {
              requestKey = null; requestContext = null;
            }), child: const Text('Discard pending request')),
        ]),
        if (isLocalDemo) const Text('AI requires a connected backend. Manual editing is available.'),
        if (status != null) Padding(
          padding: const EdgeInsets.only(top: 9),
          child: Text(status!, style: const TextStyle(fontSize: 12, color: muted)),
        ),
        const SizedBox(height: 11),
        for (final item in d.aiSuggestions.where((s) => s['status'] == 'pending'))
          Padding(padding: const EdgeInsets.only(bottom: 8),
            child: studioCard(padding: const EdgeInsets.all(10), child: Column(
              crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text("${item['kind']}: ${item['title']}", style: const TextStyle(fontWeight: FontWeight.w600)),
                Wrap(spacing: 7, children: [
                  TextButton(onPressed: disabled ? null : () => _accept(item), child: const Text('Accept')),
                  TextButton(onPressed: disabled ? null : () async {
                    final value = await editText(context, title: 'Edit suggestion', initial: item['title'] ?? '', lines: 3);
                    if (!mounted || !c.canUseServerAi || value == null || value.trim().isEmpty || value.length > 620) return;
                    c.change(() => item['title'] = value.trim());
                    setState(() {});
                  }, child: const Text('Edit')),
                  TextButton(onPressed: disabled ? null : () {
                    c.change(() => item['status'] = 'rejected');
                    setState(() {});
                  }, child: const Text('Reject')),
                ]),
              ],
            )),
          ),
        for (final item in d.aiSuggestions.where((s) =>
            s['status'] == 'accepted' && ['role', 'navigation', 'next step'].contains(s['kind'])))
          ListTile(dense: true, title: Text(item['title'] ?? ''),
            subtitle: Text("Accepted ${item['kind']} note — use during manual design review")),
        OutlinedButton.icon(
          onPressed: disabled ? null : _save,
          icon: const Icon(Icons.save_outlined), label: const Text('Save reviewed suggestions'),
        ),
      ],
    ));
 develop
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
    setState(() => busy = true);
    try {
 Varmitha
      final ok = await controller.save(ref.read(apiClientProvider));
      if (!_current(controller, generation)) return;
      if (ok && job != null) {
        _recovery.clear(job);
        _completedJobId = null;
      }
      setState(
        () =>
            status =
                ok
                    ? 'Reviewed suggestions saved.'
                    : 'Save failed; review draft status.',
      );

      final ok = await widget.controller.save(ref.read(apiClientProvider));
      if (ok && completedJob != null) {
        StudioJobRecovery.clear(recoveryKey, completedJob!);
        completedJob = null;
      }
      if (mounted) setState(() => status = ok ? 'Reviewed suggestions saved.' : 'Save failed; review draft status.');
 develop
    } finally {
      if (_current(controller, generation)) setState(() => busy = false);
    }
  }

  Future<void> _submit() async {
    final c = widget.controller;
Varmitha
    if (!c.canUseServerAi || busy || cancelling || _completedJobId != null) {
      return;
    }
    final generation = _generation;
    final recovery = _recovery;
    jobId ??= recovery.read();
    if (jobId == null && !consent) return;
    setState(() {
      busy = true;
      status = 'Preparing authenticated request…';
    });

    if (!c.canUseServerAi || busy || (jobId == null && !consent)) return;
    setState(() { busy = true; status = 'Preparing authenticated request…'; });
 develop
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
            final confirmed = await repo.confirmedRequirements();
            if (!_current(c, generation) || !c.canUseServerAi) return;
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
          if (generation == authSession.generation) {
            recovery.remember(receipt.id);
          }
          if (!_current(c, generation)) return;
          jobId = receipt.id;
        } finally {
          recovery.endSubmission();
        }
 Varmitha

        final receipt = await repo.submitBuilder(requestContext!, requestKey!);
        repo.ensureSession();
        StudioJobRecovery.remember(recoveryKey, receipt.id);
        if (!mounted) return;
        jobId = receipt.id;
develop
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
 Varmitha
            _completedJobId = id;
            setState(
              () =>
                  status =
                      'Received ${additions.length} suggestions. Review before saving.',
            );
          } else {
            recovery.clear(id);

            completedJob = id;
            setState(() => status = 'Received ${additions.length} suggestions. Review before saving.');
          } else {
            StudioJobRecovery.clear(recoveryKey, id);
 develop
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
    if (id == null || cancelling || !c.canUseServerAi) return;
    setState(() => cancelling = true);
    try {
      final repo = StudioAiRepository(ref.read(apiClientProvider), c.projectId);
      final job = await repo.job(id, cancel: true);
      if (!_current(c, generation) || jobId != id) return;
      setState(() {
 Varmitha
        status =
            job.state == 'cancelled'
                ? 'Job cancelled.'
                : 'Cancellation requested; check job status.';
        if (job.state == 'cancelled') {
          _recovery.clear(id);
          jobId = null;
          requestKey = null;
          requestContext = null;

        status = job.state == 'cancelled' ? 'Job cancelled.' : 'Cancellation requested; check job status.';
        if (job.state == 'cancelled') {
          StudioJobRecovery.clear(recoveryKey, id);
          jobId = null; requestKey = null; requestContext = null;
 develop
        }
      });
    } catch (e) {
      if (_current(c, generation)) setState(() => status = studioAiError(e));
    } finally {
      if (_current(c, generation)) setState(() => cancelling = false);
    }
  }
}
