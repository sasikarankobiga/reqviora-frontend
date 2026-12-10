part of 'admin_storage_review_page.dart';

extension _StorageReviewView on _AdminStorageReviewPageState {
  Widget _buildStorageReview(BuildContext context) {
    final report = _inspection;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          uiText(
            context,
            'Private storage review',
            'தனிப்பட்ட சேமிப்பக மதிப்பாய்வு',
          ),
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
              OutlinedButton.icon(
                onPressed: _busy ? null : _chooseDay,
                icon: const Icon(Icons.calendar_today),
                label: Text(
                  uiText(context, 'UTC day: $_date', 'UTC நாள்: $_date'),
                ),
              ),
              FilterChip(
                label: Text(
                  uiText(
                    context,
                    'Record logical quarantine',
                    'தர்க்கரீதியான தனிமைப்படுத்தலைப் பதிவு செய்',
                  ),
                ),
                selected: _record,
                onSelected:
                    _busy
                        ? null
                        : (v) => _refreshStorage(() {
                          _record = v;
                          _cursor = null;
                        }),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : () => _inspect(),
                icon: const Icon(Icons.inventory_2_outlined),
                label: Text(
                  uiText(context, 'Start inspection', 'ஆய்வைத் தொடங்கு'),
                ),
              ),
              if (_cursor != null)
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _inspect(resume: true),
                  icon: const Icon(Icons.navigate_next),
                  label: Text(
                    uiText(
                      context,
                      'Resume next page',
                      'அடுத்த பக்கத்தைத் தொடரவும்',
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(storageSafetyExplanation(context)),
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
          if (report != null) ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 18,
                  runSpacing: 10,
                  children: [
                    Text('${storageLabel(context, 'Scope')}: ${report.scope}'),
                    Text(
                      '${storageLabel(context, 'Ignored')}: ${report.ignored}',
                    ),
                    Text(
                      '${storageLabel(context, 'Quarantine recorded')}: ${storageBoolean(context, report.quarantineRecorded)}',
                    ),
                    Text(
                      '${storageLabel(context, 'Deletion enabled')}: ${storageBoolean(context, report.deletionEnabled)}',
                    ),
                    if (report.truncated)
                      Chip(
                        label: Text(
                          storageLabel(context, 'Incomplete inventory warning'),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (report.objects.isEmpty)
              Text(
                uiText(
                  context,
                  'This page contained no reviewable objects.',
                  'இந்தப் பக்கத்தில் மதிப்பாய்வு செய்யக்கூடிய பொருட்கள் இல்லை.',
                ),
              ),
            for (final item in report.objects)
              Card(
                child: ListTile(
                  title: Text(storageState(context, item.state)),
                  subtitle: SelectableText(
                    '${storageLabel(context, 'Object')}: ${item.objectId}\n${storageLabel(context, 'Modified')}: ${item.modifiedAt.toLocal()}\n${storageLabel(context, 'First observed')}: ${item.firstObservedAt?.toLocal() ?? storageLabel(context, 'Not recorded')}\n${storageLabel(context, 'Review eligible')}: ${item.reviewDueAt?.toLocal() ?? storageLabel(context, 'Not scheduled')}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: uiText(
                      context,
                      'Transition history',
                      'நிலை மாற்ற வரலாறு',
                    ),
                    onPressed: _busy ? null : () => _showHistory(item.objectId),
                    icon: const Icon(Icons.history),
                  ),
                ),
              ),
          ],
          if (_history != null)
            Card(
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      uiText(
                        context,
                        'Observation history',
                        'அவதானிப்பு வரலாறு',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SelectableText(
                      '${storageLabel(context, 'Object')}: ${_history!.objectId}\n${storageLabel(context, 'Scope')}: ${_history!.scope}\n${storageLabel(context, 'Day')}: ${_history!.day}\n${storageLabel(context, 'Protected')}: ${storageBoolean(context, _history!.protected)}\n${storageLabel(context, 'Version')}: ${_history!.version}',
                    ),
                    const SizedBox(height: 8),
                    for (final event in _history!.events)
                      Text(
                        '${event['occurredAt']} · ${storageLabel(context, 'Protected')}: ${event['protected'] is bool ? storageBoolean(context, event['protected'] as bool) : event['protected']} · ${storageLabel(context, 'Previous')}: ${event['previousVersion'] ?? storageLabel(context, 'None')}',
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
