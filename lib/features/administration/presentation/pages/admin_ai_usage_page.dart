import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import 'admin_ai_usage_labels.dart';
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
  static const _limit = 50;
  @override
  void dispose() {
    _project.dispose();
    super.dispose();
  }

  Future<void> _load({int offset = 0}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final repo = AiUsageRepository(ref.read(apiClientProvider));
      final project = _project.text.trim();
      final values = await Future.wait([
        repo.adminSummary(projectId: project, days: _days),
        repo.adminAttempts(
          projectId: project,
          days: _days,
          offset: offset,
          limit: _limit,
        ),
      ]);
      if (mounted) {
        setState(() {
          _summary = values[0] as AiUsageWindow;
          _attempts = values[1] as List<AiUsageAttempt>;
          _offset = offset;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _error =
                  e is ApiException && e.statusCode == 403
                      ? 'Administrator MFA authorization is required.'
                      : 'AI usage could not be loaded.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _tokens(int? value) =>
      value?.toString() ??
      uiText(
        context,
        'Unknown / unreported',
        'தெரியவில்லை / அறிக்கையிடப்படவில்லை',
      );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        uiText(context, 'Administrator AI usage', 'நிர்வாக AI பயன்பாடு'),
      ),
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
                decoration: InputDecoration(
                  labelText: uiText(
                    context,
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
                          child: Text(uiText(context, '$x days', '$x நாட்கள்')),
                        ),
                      )
                      .toList(),
              onChanged: _busy ? null : (v) => setState(() => _days = v ?? 30),
            ),
            FilledButton.icon(
              onPressed: _busy ? null : () => _load(),
              icon: const Icon(Icons.refresh),
              label: Text(uiText(context, 'Load', 'ஏற்று')),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          uiText(
            context,
            'Attempt accounting is shown separately from AI job lifecycle monitoring. Unknown provider token usage is never treated as zero.',
            'AI பணிகளின் நிலைக் கண்காணிப்பிலிருந்து முயற்சிக் கணக்கீடு தனியாகக் காட்டப்படுகிறது. தெரியாத token பயன்பாடு பூச்சியமாகக் கருதப்படுவதில்லை.',
          ),
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(),
          ),
        if (_error != null)
          Text(
            localizedPageError(context, _error!),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (_summary != null) ...[
          const SizedBox(height: 18),
          Text(
            uiText(
              context,
              'Provider and operation summary',
              'சேவை வழங்குநர் மற்றும் செயல்பாட்டுச் சுருக்கம்',
            ),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          for (final group in _summary!.groups)
            Card(
              child: ListTile(
                title: Text('${group.provider} · ${group.operation}'),
                subtitle: Text(
                  'Attempts ${group.attempts} · Successful HTTP ${group.successfulHttpResponses} · Unresolved ${group.unresolved}\nReported tokens: ${_tokens(group.reportedTotalTokens)} (${group.attemptsWithReportedTotal} attempts)',
                ),
              ),
            ),
        ],
        const SizedBox(height: 18),
        Text(
          uiText(context, 'Individual attempts', 'தனிப்பட்ட முயற்சிகள்'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (!_busy && _attempts.isEmpty)
          Text(
            uiText(
              context,
              'No attempts in this period.',
              'இந்தக் காலப்பகுதியில் முயற்சிகள் இல்லை.',
            ),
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
                    child: SelectableText(
                      'Attempt: ${item.id}\nRequest: ${item.requestId}\nProject: ${item.projectId}\nJob: ${item.jobId ?? 'Not associated'}\nHTTP: ${item.httpStatus?.toString() ?? 'Unknown'}\nInput tokens: ${_tokens(item.inputTokens)}\nOutput tokens: ${_tokens(item.outputTokens)}\nTotal tokens: ${_tokens(item.totalTokens)}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed:
                  _offset == 0 || _busy
                      ? null
                      : () =>
                          _load(offset: (_offset - _limit).clamp(0, 1 << 30)),
              tooltip: uiText(context, 'Previous page', 'முந்தைய பக்கம்'),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${_offset + 1}–${_offset + _attempts.length}'),
            IconButton(
              onPressed:
                  _attempts.length < _limit || _busy
                      ? null
                      : () => _load(offset: _offset + _limit),
              tooltip: uiText(context, 'Next page', 'அடுத்த பக்கம்'),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    ),
  );
}
