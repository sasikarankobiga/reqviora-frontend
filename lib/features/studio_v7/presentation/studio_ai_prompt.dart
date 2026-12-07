import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/language_settings.dart';
import '../data/studio_job_recovery.dart';
import '../../projects/application/projects_providers.dart';
import '../data/studio_ai_repository.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import '../../privacy/presentation/external_ai_policy_dialog.dart';

part 'studio_ai_prompt_view.dart';
part 'studio_ai_status_localization.dart';
part 'studio_ai_submission.dart';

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

  late StudioJobRecovery _recovery;
  int _generation = authSession.generation;
  String? _completedJobId;
  StreamSubscription<void>? _recoveryChanges;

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
    unawaited(_recoveryChanges?.cancel());
    _generation = authSession.generation;
    _recovery = StudioJobRecovery(
      authSession.browserUserId,
      widget.controller.projectId,
      _generation,
    );
    jobId = _recovery.read();
    requestKey = _recovery.readPendingKey();
    _completedJobId = null;
    busy = false;
    cancelling = false;
    consent = false;
    status =
        jobId == null
            ? null
            : 'Previous AI job found. Resume to retrieve its status and suggestions.';
    final controller = widget.controller;
    final generation = _generation;
    _recoveryChanges = _recovery.changes.listen((_) {
      if (!_current(controller, generation) ||
          busy ||
          cancelling ||
          _completedJobId != null) {
        return;
      }
      setState(() {
        jobId = _recovery.read();
        requestKey = _recovery.readPendingKey();
      });
    });
  }

  @override
  void dispose() {
    unawaited(_recoveryChanges?.cancel());
    super.dispose();
  }

  bool get _unresolvedSubmission => jobId == null && requestKey != null;

  String _receiptText(String en, String ta) => uiText(context, en, ta);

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

  Future<void> _submit() => _submitRequest();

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
        }
      });
    } catch (e) {
      if (_current(c, generation)) setState(() => status = studioAiError(e));
    } finally {
      if (_current(c, generation)) setState(() => cancelling = false);
    }
  }
}
