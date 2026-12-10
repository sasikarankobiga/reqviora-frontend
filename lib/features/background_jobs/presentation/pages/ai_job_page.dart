import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../l10n/language_settings.dart';
import '../../../auth/application/auth_providers.dart';
import '../../../projects/application/projects_providers.dart';
import '../../../projects/domain/project.dart';
import '../../data/repositories/ai_job_repository.dart';
import '../../data/repositories/ai_job_recovery_store.dart';
import '../../data/repositories/ai_job_recovery_store_stub.dart'
    if (dart.library.js_interop) '../../data/repositories/ai_job_recovery_store_web.dart'
    as recovery_platform;
import '../../../privacy/data/external_ai_policy_repository.dart';
import '../../../privacy/presentation/external_ai_policy_dialog.dart';
import '../../../../core/network/api_client.dart';

class AiJobPage extends ConsumerStatefulWidget {
  const AiJobPage({super.key, this.pollInterval = const Duration(seconds: 2)});

  final Duration pollInterval;

  @override
  ConsumerState<AiJobPage> createState() => _AiJobPageState();
}

class _AiJobPageState extends ConsumerState<AiJobPage> {
  final _prompt = TextEditingController();
  String? _projectId;
  String? _requestKey;
  String? _requestPrompt;
  String? _requestProject;

  AiJobStatus? _job;

  bool _consent = false;
  bool _submitting = false;
  bool _monitoring = false;

  String? _error;
  int _operation = 0;
  int _generation = authSession.generation;
  late final AiJobRecoveryStore _recovery;

  bool get _busy => _submitting || _monitoring;

  AiJobRepository get _repository =>
      AiJobRepository(ref.read(authRepositoryProvider).api);

  @override
  void initState() {
    super.initState();
    _recovery = recovery_platform.createAiJobRecoveryStore();
    authSession.addListener(_sessionChanged);
    Future.microtask(_restore);
  }

  Future<void> _restore() async {
    final userId = authSession.browserUserId;
    if (!mounted || userId == null || !authSession.authenticated) return;
    final recovery = _recovery.load(userId);
    if (recovery == null) return;
    final operation = ++_operation;
    try {
      final status = await _repository.getStatus(recovery.jobId);
      if (!_active(operation)) return;
      setState(() {
        _projectId = recovery.projectId;
        _job = status;
      });
      if (!status.isTerminal) await _monitor(status.id);
    } on ApiException catch (error) {
      if (error.statusCode == 404 && authSession.browserUserId == userId) {
        _recovery.clear(userId);
      }
    }
  }

  void _sessionChanged() {
    if (!mounted || _generation == authSession.generation) {
      return;
    }

    _generation = authSession.generation;
    _operation++;
    _prompt.clear();

    setState(() {
      _job = null;
      _projectId = null;
      _requestKey = null;
      _requestPrompt = null;
      _requestProject = null;
      _consent = false;
      _submitting = false;
      _monitoring = false;
      _error = null;
    });
  }

  bool _active(int operation) =>
      mounted &&
      authSession.authenticated &&
      _generation == authSession.generation &&
      operation == _operation;

  @override
  void dispose() {
    authSession.removeListener(_sessionChanged);
    _operation++;
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!authSession.authenticated || !_consent || _busy) {
      return;
    }

    final prompt = _prompt.text.trim();

    if (prompt.isEmpty || prompt.length > 100000) {
      setState(() {
        _error = uiText(
          context,
          'Enter a valid AI prompt.',
          'சரியான AI கோரிக்கையை உள்ளிடவும்.',
        );
      });
      return;
    }

    final projects = ref.read(projectsProvider).asData?.value;
    final projectId = _projectId;
    if (projectId == null ||
        projects == null ||
        !projects.any((p) => p.id == projectId)) {
      return;
    }
    if (_requestKey == null ||
        _requestPrompt != prompt ||
        _requestProject != projectId) {
      final random = Random.secure();
      _requestKey =
          List.generate(
            16,
            (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
          ).join();
      _requestPrompt = prompt;
      _requestProject = projectId;
    }
    final operation = ++_operation;

    setState(() {
      _submitting = true;
      _job = null;
      _error = null;
    });

    try {
      final job = await _repository.submit(
        prompt,
        projectId: projectId,
        requestKey: _requestKey!,
      );

      if (!_active(operation)) return;

      setState(() {
        _job = job;
        _requestKey = null;
        _requestPrompt = null;
        _requestProject = null;
        _prompt.clear();
        _consent = false;
        _submitting = false;
      });
      final userId = authSession.browserUserId;
      if (userId != null) {
        _recovery.save(
          userId,
          AiJobRecovery(jobId: job.id, projectId: projectId),
        );
      }

      await _monitor(job.id);
    } catch (failure) {
      if (!_active(operation)) return;

      setState(() {
        _error =
            isExternalAiConsentError(failure)
                ? externalAiConsentMessage
                : failure is ApiException && failure.statusCode == 429
                ? 'AI quota or rate limit reached. Try again later.'
                : uiText(
                  context,
                  'Submission could not be confirmed. Do not retry automatically.',
                  'கோரிக்கை உறுதிப்படுத்தப்படவில்லை. தானாக மீண்டும் அனுப்ப வேண்டாம்.',
                );
      });
    } finally {
      if (_active(operation)) {
        setState(() => _submitting = false);
      }
    }
  }

  Future<void> _monitor(String jobId) async {
    if (!authSession.authenticated || _busy) return;

    final operation = ++_operation;

    setState(() {
      _monitoring = true;
      _error = null;
    });

    try {
      final result = await _repository.poll(
        jobId,
        interval: widget.pollInterval,
        isCancelled: () => !_active(operation),
        onStatus: (status) {
          if (!_active(operation)) return;
          setState(() => _job = status);
        },
      );

      if (!_active(operation)) return;

      setState(() => _job = result);
    } on AiJobPollingCancelled {
      // Monitoring stopped locally. The server job is not cancelled.
    } on AiJobPollingTimeout {
      if (!_active(operation)) return;

      setState(() {
        _error = uiText(
          context,
          'Monitoring timed out. Resume to check the same job.',
          'கண்காணிப்பு நேரம் முடிந்தது. அதே வேலையை மீண்டும் கண்காணிக்கவும்.',
        );
      });
    } catch (_) {
      if (!_active(operation)) return;

      setState(() {
        _error = uiText(
          context,
          'Job status is unavailable. Resume to check again.',
          'வேலையின் நிலை கிடைக்கவில்லை. மீண்டும் சரிபார்க்கவும்.',
        );
      });
    } finally {
      if (_active(operation)) {
        setState(() => _monitoring = false);
      }
    }
  }

  void _stopMonitoring() {
    if (!_monitoring) return;

    _operation++;

    setState(() {
      _monitoring = false;
      _error = null;
    });
  }

  Future<void> _cancelJob() async {
    final job = _job;
    if (job == null || job.isTerminal || _busy) return;
    final operation = ++_operation;
    setState(() {
      _monitoring = false;
      _submitting = true;
      _error = null;
    });
    try {
      final cancelled = await _repository.cancel(job.id);
      if (_active(operation)) setState(() => _job = cancelled);
    } catch (_) {
      if (_active(operation)) {
        setState(
          () =>
              _error = uiText(
                context,
                'The server could not cancel this job.',
                'இந்த வேலையை சேவையகத்தால் ரத்து செய்ய முடியவில்லை.',
              ),
        );
      }
    } finally {
      if (_active(operation)) setState(() => _submitting = false);
    }
  }

  String _stateLabel(AiJobState state) {
    return switch (state) {
      AiJobState.queued => uiText(context, 'Queued', 'வரிசையில் உள்ளது'),
      AiJobState.running => uiText(context, 'Running', 'செயல்படுகிறது'),
      AiJobState.completed => uiText(context, 'Completed', 'முடிந்தது'),
      AiJobState.failed => uiText(context, 'Failed', 'தோல்வியடைந்தது'),
      AiJobState.cancelled => uiText(
        context,
        'Cancelled',
        'ரத்து செய்யப்பட்டது',
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    final authenticated = authSession.authenticated;
    final job = _job;
    final unfinished = job != null && !job.isTerminal;
    final projects = authenticated ? ref.watch(projectsProvider) : null;
    final available = projects?.asData?.value ?? const <ProjectSummary>[];
    final selected =
        available.any((p) => p.id == _projectId) ? _projectId : null;

    return Scaffold(
      appBar: AppBar(
        title: Text(uiText(context, 'AI Job Monitor', 'AI வேலை கண்காணிப்பு')),
        actions: const [LanguageSwitcher()],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  uiText(context, 'AI background jobs', 'AI பின்னணி வேலைகள்'),
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(
                  uiText(
                    context,
                    'Results are advisory and do not modify project requirements or approved designs.',
                    'முடிவுகள் ஆலோசனைக்கானவை. திட்டத் தேவைகள் அல்லது அங்கீகரிக்கப்பட்ட வடிவமைப்புகளை மாற்றாது.',
                  ),
                ),
                const SizedBox(height: 16),
                if (!authenticated)
                  Text(
                    uiText(
                      context,
                      'Sign in to use AI jobs.',
                      'AI வேலைகளைப் பயன்படுத்த உள்நுழையவும்.',
                    ),
                  ),
                if (authenticated) ...[
                  if (projects?.isLoading == true)
                    const LinearProgressIndicator(),
                  if (projects?.hasError == true)
                    TextButton(
                      onPressed: () => ref.invalidate(projectsProvider),
                      child: Text(
                        uiText(
                          context,
                          'Retry loading projects',
                          'திட்டங்களை மீண்டும் ஏற்றுக',
                        ),
                      ),
                    ),
                  DropdownButton<String>(
                    key: const ValueKey('ai-job-project'),
                    isExpanded: true,
                    value: selected,
                    hint: Text(
                      uiText(
                        context,
                        'Select a project',
                        'திட்டத்தைத் தேர்ந்தெடுக்கவும்',
                      ),
                    ),
                    items: [
                      for (final p in available)
                        DropdownMenuItem(
                          value: p.id,
                          child: Text(
                            p.referenceId == null
                                ? p.name
                                : '${p.name} · ${p.referenceId}',
                          ),
                        ),
                    ],
                    onChanged:
                        _busy || unfinished
                            ? null
                            : (id) => setState(() => _projectId = id),
                  ),
                  if (available.isEmpty && projects?.isLoading != true)
                    Text(
                      uiText(
                        context,
                        'An existing project is required.',
                        'ஏற்கனவே உள்ள திட்டம் தேவை.',
                      ),
                    ),
                ],
                TextField(
                  key: const ValueKey('ai-job-prompt'),
                  controller: _prompt,
                  enabled: authenticated && !_busy && !unfinished,
                  minLines: 4,
                  maxLines: 8,
                  maxLength: 100000,
                  decoration: InputDecoration(
                    labelText: uiText(context, 'AI prompt', 'AI கோரிக்கை'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                CheckboxListTile(
                  key: const ValueKey('ai-job-consent'),
                  contentPadding: EdgeInsets.zero,
                  value: _consent,
                  onChanged:
                      authenticated && !_busy && !unfinished
                          ? (value) => setState(() => _consent = value ?? false)
                          : null,
                  title: Text(
                    uiText(
                      context,
                      'I consent to sending this prompt to the AI service.',
                      'இந்தக் கோரிக்கையை AI சேவைக்கு அனுப்ப ஒப்புக்கொள்கிறேன்.',
                    ),
                  ),
                  subtitle: Text(
                    uiText(
                      context,
                      'Do not include passwords or confidential credentials.',
                      'கடவுச்சொற்கள் அல்லது இரகசியச் சான்றுகளைச் சேர்க்க வேண்டாம்.',
                    ),
                  ),
                ),
                ExternalAiPolicyButton(disabled: !authenticated || _submitting),
                FilledButton(
                  key: const ValueKey('ai-job-submit'),
                  onPressed:
                      authenticated &&
                              selected != null &&
                              _consent &&
                              !_busy &&
                              !unfinished
                          ? _submit
                          : null,
                  child: Text(
                    _submitting
                        ? uiText(context, 'Submitting...', 'அனுப்புகிறது...')
                        : uiText(
                          context,
                          'Submit AI job',
                          'AI வேலையை அனுப்புக',
                        ),
                  ),
                ),
                if (job != null) ...[
                  const Divider(height: 32),
                  SelectableText('Job ID: ${job.referenceId ?? job.id}'),
                  const SizedBox(height: 12),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _stateLabel(job.state),
                      key: const ValueKey('ai-job-status'),
                    ),
                  ),
                  if (_monitoring) ...[
                    const SizedBox(height: 12),
                    const LinearProgressIndicator(),
                    OutlinedButton(
                      key: const ValueKey('ai-job-stop'),
                      onPressed: _stopMonitoring,
                      child: Text(
                        uiText(
                          context,
                          'Stop monitoring',
                          'கண்காணிப்பை நிறுத்துக',
                        ),
                      ),
                    ),
                  ],
                  if (unfinished && !_busy)
                    Wrap(
                      spacing: 10,
                      children: [
                        OutlinedButton(
                          key: const ValueKey('ai-job-resume'),
                          onPressed:
                              authenticated ? () => _monitor(job.id) : null,
                          child: Text(
                            uiText(
                              context,
                              'Resume monitoring',
                              'மீண்டும் கண்காணிக்கவும்',
                            ),
                          ),
                        ),
                        TextButton.icon(
                          key: const ValueKey('ai-job-cancel'),
                          onPressed: authenticated ? _cancelJob : null,
                          icon: const Icon(Icons.cancel_outlined),
                          label: Text(
                            uiText(
                              context,
                              'Cancel server job',
                              'சேவையக வேலையை ரத்து செய்',
                            ),
                          ),
                        ),
                      ],
                    ),
                  if (job.state == AiJobState.failed)
                    Text(
                      uiText(
                        context,
                        'AI provider request failed.',
                        'AI சேவைக் கோரிக்கை தோல்வியடைந்தது.',
                      ),
                    ),
                  if (job.state == AiJobState.completed)
                    SelectableText(
                      job.result ?? '',
                      key: const ValueKey('ai-job-result'),
                    ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),
                Text(
                  uiText(
                    context,
                    'Stopping monitoring does not cancel the server job. Browser recovery stores only the account-scoped job and project identifiers.',
                    'கண்காணிப்பை நிறுத்துவது சேவையக வேலையை ரத்து செய்யாது. உலாவி மீட்பு கணக்குடன் இணைக்கப்பட்ட வேலை மற்றும் திட்ட அடையாளங்களை மட்டுமே சேமிக்கிறது.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
