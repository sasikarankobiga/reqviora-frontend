import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import '../../../ai_usage/data/ai_usage_repository.dart';
import '../../../ai_usage/domain/ai_usage_models.dart';
import '../../../projects/application/projects_providers.dart';

class AdminAiUsagePage extends ConsumerStatefulWidget {
  const AdminAiUsagePage({super.key});
  @override
  ConsumerState<AdminAiUsagePage> createState() => _AdminAiUsagePageState();
}

class _AdminAiUsagePageState extends ConsumerState<AdminAiUsagePage> {
  final _project = TextEditingController();
  int _days = 30, _offset = 0;
  bool _busy = false;
  String? _error;
  AiUsageWindow? _summary;
  List<AiUsageAttempt> _attempts = const [];
  ({String project, int days})? _appliedFilter;
  static const _limit = 50;
  @override
  void dispose() {
    _project.dispose();
    super.dispose();
  }

  Future<void> _load({int? offset}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = AiUsageRepository(ref.read(apiClientProvider));
      final previous = _appliedFilter;
      final filter =
          (offset == null ? null : previous) ??
          (project: _project.text.trim(), days: _days);
      final reloadSummary = offset == null || previous == null;
      final values = await Future.wait([
        if (reloadSummary)
          repo.adminSummary(projectId: filter.project, days: filter.days),
        repo.adminAttempts(
          projectId: filter.project,
          days: filter.days,
          offset: offset ?? 0,
          limit: _limit,
        ),
      ]);
      if (mounted) {
        setState(() {
          if (reloadSummary) _summary = values.first as AiUsageWindow;
          _attempts = values.last as List<AiUsageAttempt>;
          _appliedFilter = filter;
          _offset = offset ?? 0;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _error =
                  e is ApiException && e.statusCode == 403
                      ? _t(
                        'Administrator MFA authorization is required.',
                        'நிர்வாகி பலகூறு அங்கீகாரம் தேவை.',
                      )
                      : _t(
                        'AI usage could not be loaded.',
                        'AI பயன்பாட்டு விவரங்களை ஏற்ற முடியவில்லை.',
                      ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _t(String en, String ta) => uiText(context, en, ta);
  String _tokens(int? value) =>
      value?.toString() ??
      _t('Unknown / unreported', 'தெரியவில்லை / தெரிவிக்கப்படவில்லை');

  String _attemptDetails(AiUsageAttempt item) => [
    '${_t('Attempt', 'முயற்சி')}: ${item.id}',
    '${_t('Request', 'கோரிக்கை')}: ${item.requestId}',
    '${_t('Project', 'திட்டம்')}: ${item.projectId}',
    '${_t('Job', 'பணி')}: ${item.jobId ?? _t('Not associated', 'இணைக்கப்படவில்லை')}',
    'HTTP: ${item.httpStatus ?? _t('Unknown', 'தெரியவில்லை')}',
    '${_t('Input tokens', 'உள்ளீட்டுக் குறியீடுகள்')}: ${_tokens(item.inputTokens)}',
    '${_t('Output tokens', 'வெளியீட்டுக் குறியீடுகள்')}: ${_tokens(item.outputTokens)}',
    '${_t('Total tokens', 'மொத்தக் குறியீடுகள்')}: ${_tokens(item.totalTokens)}',
  ].join('\n');
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_t('Administrator AI usage', 'நிர்வாகி AI பயன்பாடு')),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SizedBox(
              width: 360,
              child: TextField(
                controller: _project,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: _t(
                    'Project UUID (optional)',
                    'திட்ட UUID (விருப்பத்திற்குரியது)',
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            DropdownButton<int>(
              value: _days,
              items:
                  const [7, 30, 90]
                      .map(
                        (x) => DropdownMenuItem(
                          value: x,
                          child: Text(_t('$x days', '$x நாட்கள்')),
                        ),
                      )
                      .toList(),
              onChanged: _busy ? null : (v) => setState(() => _days = v ?? 30),
            ),
            FilledButton.icon(
              onPressed: _busy ? null : () => _load(),
              icon: const Icon(Icons.refresh),
              label: Text(_t('Load', 'ஏற்று')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          _t(
            'This view counts provider attempts. Token totals require reported usage.',
            'இந்தப் பார்வை வழங்குநர் முயற்சிகளைக் கணக்கிடுகிறது. தெரிவிக்கப்பட்ட பயன்பாடு இருந்தால் மட்டுமே மொத்தம் காட்டப்படும்.',
          ),
        ),
        if (_busy)
          Padding(
            padding: const EdgeInsets.all(12),
            child: LinearProgressIndicator(
              semanticsLabel: _t(
                'Loading AI usage',
                'AI பயன்பாட்டு விவரங்கள் ஏற்றப்படுகின்றன',
              ),
            ),
          ),
        if (_error != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        if (_summary != null) ...[
          const SizedBox(height: 18),
          Text(
            _t(
              'Provider and operation summary',
              'வழங்குநர் மற்றும் செயல்பாட்டுச் சுருக்கம்',
            ),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final group in _summary!.groups)
            Card(
              child: ListTile(
                title: Text('${group.provider} · ${group.operation}'),
                subtitle: Text(
                  _t(
                    'Attempts ${group.attempts} · Successful HTTP ${group.successfulHttpResponses} · Unresolved ${group.unresolved}\nReported tokens: ${_tokens(group.reportedTotalTokens)} (${group.attemptsWithReportedTotal} attempts)',
                    'முயற்சிகள் ${group.attempts} · வெற்றிகரமான HTTP ${group.successfulHttpResponses} · தீர்க்கப்படாதவை ${group.unresolved}\nதெரிவிக்கப்பட்ட குறியீடுகள்: ${_tokens(group.reportedTotalTokens)} (${group.attemptsWithReportedTotal} முயற்சிகள்)',
                  ),
                ),
              ),
            ),
        ],
        const SizedBox(height: 18),
        Text(
          _t('Individual attempts', 'தனிப்பட்ட முயற்சிகள்'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (!_busy && _attempts.isEmpty)
          Text(
            _t('No attempts in this period.', 'இக்காலத்தில் முயற்சிகள் இல்லை.'),
          ),
        for (final item in _attempts)
          Card(
            child: ExpansionTile(
              title: Text(
                '${item.provider} · ${item.operation} · ${item.outcome}',
              ),
              subtitle: Text(item.startedAt.toLocal().toString()),
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: SelectableText(_attemptDetails(item)),
                  ),
                ),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              tooltip: _t('Previous page', 'முந்தைய பக்கம்'),
              onPressed:
                  _offset == 0 || _busy
                      ? null
                      : () =>
                          _load(offset: (_offset - _limit).clamp(0, 1 << 30)),
              icon: const Icon(Icons.chevron_left),
            ),
            if (_attempts.isNotEmpty)
              Text('${_offset + 1}–${_offset + _attempts.length}'),
            IconButton(
              tooltip: _t('Next page', 'அடுத்த பக்கம்'),
              onPressed:
                  _attempts.length < _limit || _busy
                      ? null
                      : () => _load(offset: _offset + _limit),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    ),
  );
}
