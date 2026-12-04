import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../l10n/language_settings.dart';
import '../../projects/application/projects_providers.dart';
import '../data/ai_usage_repository.dart';
import '../domain/ai_usage_models.dart';

class ProjectAiUsagePage extends ConsumerStatefulWidget {
  const ProjectAiUsagePage({super.key, required this.projectId});
  final String projectId;
  @override
  ConsumerState<ProjectAiUsagePage> createState() => _ProjectAiUsagePageState();
}

class _ProjectAiUsagePageState extends ConsumerState<ProjectAiUsagePage> {
  int _days = 30;
  bool _busy = false;
  String? _error;
  AiUsageWindow? _usage;
  AiQuota? _quota;
  DateTime? _retryAt;
  Timer? _retryTimer;
  @override
  void initState() {
    super.initState();
    Future.microtask(_load);
  }

  @override
  void dispose() {
    _retryTimer?.cancel();
    super.dispose();
  }

  bool get _canLoad => !_busy && !(_retryAt?.isAfter(DateTime.now()) ?? false);

  void _scheduleRetryButton() {
    _retryTimer?.cancel();
    final remaining = _retryAt?.difference(DateTime.now());
    if (remaining == null || remaining <= Duration.zero) return;
    _retryTimer = Timer(
      remaining > const Duration(minutes: 1)
          ? const Duration(minutes: 1)
          : remaining,
      () {
        if (!mounted) return;
        setState(() {});
        _scheduleRetryButton();
      },
    );
  }

  String _t(String en, String ta) => uiText(context, en, ta);
  Future<void> _load() async {
    if (!mounted || !_canLoad) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await AiUsageRepository(
        ref.read(apiClientProvider),
      ).project(widget.projectId, days: _days);
      if (mounted) {
        setState(() {
          _usage = result.$1;
          _quota = result.$2;
        });
      }
    } catch (e) {
      if (mounted) {
        if (e case ApiException(retryAfter: final delay?)) {
          _retryAt = DateTime.now().add(delay);
          _scheduleRetryButton();
        }
        setState(
          () =>
              _error =
                  e is ApiException && e.statusCode == 429
                      ? _t(
                        'Rate limit reached. Retry after the server window.',
                        'விகித வரம்பு எட்டப்பட்டது. சேவையக காலப்பகுதிக்குப் பிறகு முயலவும்.',
                      )
                      : _t(
                        'AI usage is unavailable.',
                        'AI பயன்பாடு கிடைக்கவில்லை.',
                      ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _tokens(int? value) =>
      value?.toString() ??
      _t('Unavailable / unreported', 'கிடைக்கவில்லை / தெரிவிக்கப்படவில்லை');
  @override
  Widget build(BuildContext context) {
    final usage = _usage, quota = _quota;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('Project AI usage', 'திட்ட AI பயன்பாடு')),
        leading: IconButton(
          onPressed: () => context.go('/projects/${widget.projectId}/overview'),
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _t(
                      'Attempt-based accounting',
                      'முயற்சி அடிப்படையிலான கணக்கீடு',
                    ),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                DropdownButton<int>(
                  value: _days,
                  items:
                      const [7, 30, 90]
                          .map(
                            (x) => DropdownMenuItem(
                              value: x,
                              child: Text('$x days'),
                            ),
                          )
                          .toList(),
                  onChanged:
                      !_canLoad
                          ? null
                          : (v) {
                            if (v != null) {
                              setState(() => _days = v);
                              _load();
                            }
                          },
                ),
              ],
            ),
            Text(
              _t(
                'Provider attempts are separate from job lifecycle statistics and are not added together.',
                'வழங்குநர் முயற்சிகள் வேலை வாழ்க்கைச் சுழற்சி புள்ளிவிவரங்களிலிருந்து தனியானவை.',
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: LinearProgressIndicator(),
              ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (_error != null)
              TextButton(
                onPressed: _canLoad ? _load : null,
                child: Text(_t('Retry', 'மீண்டும் முயலவும்')),
              ),
            if (quota != null)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Wrap(
                    spacing: 22,
                    runSpacing: 12,
                    children: [
                      _Metric(
                        _t('Partition', 'வரம்பின் பிரிவு'),
                        quota.partition,
                      ),
                      _Metric(
                        _t('Window (seconds)', 'கால அளவு (விநாடிகள்)'),
                        '${quota.windowSeconds}',
                      ),
                      _Metric(
                        _t('API requests', 'API கோரிக்கைகள்'),
                        '${quota.apiRequests}',
                      ),
                      _Metric(
                        _t('AI submissions', 'AI சமர்ப்பிப்புகள்'),
                        '${quota.aiSubmissions}',
                      ),
                      _Metric(
                        _t('Stitch requests', 'Stitch கோரிக்கைகள்'),
                        '${quota.stitchRequests}',
                      ),
                      _Metric(
                        _t('Rate-limit mode', 'விகித வரம்பு முறை'),
                        quota.rateLimitMode,
                      ),
                      _Metric(
                        _t('Paid token limit', 'கட்டண டோக்கன் வரம்பு'),
                        quota.projectTokenLimit?.toString() ??
                            _t('Not configured', 'கட்டமைக்கப்படவில்லை'),
                      ),
                      if (quota.remainingProjectTokens case final remaining?)
                        _Metric(
                          _t(
                            'Remaining project tokens',
                            'மீதமுள்ள திட்ட டோக்கன்கள்',
                          ),
                          '$remaining',
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 14),
            if (usage != null && usage.groups.isEmpty)
              Text(
                _t(
                  'No AI attempts in this period.',
                  'இந்த காலப்பகுதியில் AI முயற்சிகள் இல்லை.',
                ),
              ),
            if (usage != null)
              for (final group in usage.groups)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${group.provider} · ${group.operation}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 20,
                          runSpacing: 10,
                          children: [
                            _Metric('Attempts', '${group.attempts}'),
                            _Metric(
                              'Successful HTTP',
                              '${group.successfulHttpResponses}',
                            ),
                            _Metric('Unresolved', '${group.unresolved}'),
                            _Metric(
                              'Attempts reporting tokens',
                              '${group.attemptsWithReportedTotal}',
                            ),
                            _Metric(
                              'Reported total tokens',
                              _tokens(group.reportedTotalTokens),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.label, this.value);
  final String label, value;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: 180,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        SelectableText(value, style: Theme.of(context).textTheme.titleMedium),
      ],
    ),
  );
}
