part of 'admin_reconciliation_page.dart';

extension _ReconciliationView on _AdminReconciliationPageState {
  Widget _buildReconciliation(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        uiText(context, 'Billing reconciliation', 'கட்டணக் கணக்கு ஒப்பாய்வு'),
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
                    'திட்ட UUID (விருப்பம்)',
                  ),
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
            FilterChip(
              label: Text(
                uiText(
                  context,
                  'Legacy read-only',
                  'பழைய பதிவுகள் — பார்வைக்கு மட்டும்',
                ),
              ),
              selected: _legacy,
              onSelected:
                  _busy
                      ? null
                      : (v) => _refreshReconciliation(() => _legacy = v),
            ),
            FilledButton.icon(
              onPressed: _busy ? null : () => _load(),
              icon: const Icon(Icons.search),
              label: Text(uiText(context, 'Load reports', 'அறிக்கைகளை ஏற்று')),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Text(
          uiText(
            context,
            'Only actions returned by the current server report are available. Legacy records are always review-only.',
            'தற்போதைய பின்தள அறிக்கை அனுமதிக்கும் செயல்கள் மட்டுமே கிடைக்கும். பழைய பதிவுகள் மதிப்பாய்வுக்கு மட்டுமே.',
          ),
        ),
        if (_busy)
          const Padding(
            padding: EdgeInsets.all(12),
            child: LinearProgressIndicator(),
          ),
        if (_error != null)
          Text(
            reconciliationMessage(context, _error!),
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (_notice != null)
          Text(
            reconciliationMessage(context, _notice!),
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
          ),
        if (!_busy && _items.isEmpty)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              uiText(
                context,
                'No reconciliation reports loaded.',
                'ஒப்பாய்வு அறிக்கைகள் ஏற்றப்படவில்லை.',
              ),
            ),
          ),
        for (final report in _items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${report.orderNumber} · ${reconciliationStatus(context, report.status)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SelectableText(
                    '${uiText(context, 'Order', 'ஆணை')}: ${report.orderId}\n'
                    '${uiText(context, 'Project', 'திட்டம்')}: ${report.projectId}',
                  ),
                  Text(
                    '${report.currency} ${report.legacy ? report.amountMinor : report.amountMinor / 100}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${uiText(context, 'Findings', 'கண்டறிதல்கள்')}: ${report.findings.isEmpty ? uiText(context, 'None', 'இல்லை') : reconciliationFindings(context, report.findings)}',
                  ),
                  if (report.legacy)
                    Chip(
                      label: Text(
                        uiText(
                          context,
                          'Read-only legacy evidence',
                          'பழைய சான்றுகள் — பார்வைக்கு மட்டும்',
                        ),
                      ),
                    ),
                  if (!report.legacy)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final action in report.availableActions)
                          FilledButton(
                            onPressed:
                                _busy ? null : () => _apply(report, action),
                            child: Text(reconciliationCode(context, action)),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              onPressed:
                  _offset == 0 || _busy
                      ? null
                      : () => _load(
                        offset: (_offset - _AdminReconciliationPageState._limit)
                            .clamp(0, 1 << 30),
                      ),
              tooltip: uiText(context, 'Previous page', 'முந்தைய பக்கம்'),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${_offset + 1}–${_offset + _items.length}'),
            IconButton(
              onPressed:
                  _items.length < _AdminReconciliationPageState._limit || _busy
                      ? null
                      : () => _load(
                        offset: _offset + _AdminReconciliationPageState._limit,
                      ),
              tooltip: uiText(context, 'Next page', 'அடுத்த பக்கம்'),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    ),
  );
}
