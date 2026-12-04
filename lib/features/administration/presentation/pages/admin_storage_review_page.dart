import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../projects/application/projects_providers.dart';
import '../../data/repositories/admin_release_repository.dart';
import '../../domain/admin_release_models.dart';

class AdminStorageReviewPage extends ConsumerStatefulWidget {
  const AdminStorageReviewPage({super.key});
  @override
  ConsumerState<AdminStorageReviewPage> createState() =>
      _AdminStorageReviewPageState();
}

class _AdminStorageReviewPageState
    extends ConsumerState<AdminStorageReviewPage> {
  late final AdminReleaseRepository _repo;
  DateTime _day = DateTime.now().toUtc();
  bool _record = false, _busy = false;
  String? _cursor, _error;
  StorageInspection? _inspection;
  StorageHistory? _history;
  @override
  void initState() {
    super.initState();
    _repo = AdminReleaseRepository(ref.read(apiClientProvider));
  }

  String get _date =>
      '${_day.year.toString().padLeft(4, '0')}-${_day.month.toString().padLeft(2, '0')}-${_day.day.toString().padLeft(2, '0')}';
  Future<void> _chooseDay() async {
    final day = await showDatePicker(
      context: context,
      firstDate: DateTime.utc(2020),
      lastDate: DateTime.now().toUtc(),
      initialDate: _day,
    );
    if (day != null) {
      setState(() {
        _day = DateTime.utc(day.year, day.month, day.day);
        _cursor = null;
        _inspection = null;
      });
    }
  }

  Future<void> _inspect({bool resume = false}) async {
    if (_busy) return;
    if (_record) {
      final ok = await showDialog<bool>(
        context: context,
        builder:
            (d) => AlertDialog(
              title: const Text('Record logical quarantine observations?'),
              content: const Text(
                'Objects remain in place. This records observations and starts or updates review waiting periods; it never physically deletes storage.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(d, false),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(d, true),
                  child: const Text('Record observations'),
                ),
              ],
            ),
      );
      if (ok != true || !mounted) return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _history = null;
    });
    try {
      final page = await _repo.inspectPage(
        day: _date,
        recordQuarantine: _record,
        pageSize: 100,
        cursor: resume ? _cursor : null,
      );
      if (mounted) {
        setState(() {
          _inspection = page.inspection;
          _cursor = page.nextCursor;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _error = switch (e) {
                ApiException(statusCode: 409) =>
                  'The inventory observation changed concurrently. Retry the same page.',
                ApiException(statusCode: 503) =>
                  'The private storage provider is unavailable. The cursor is preserved for retry.',
                ApiException(statusCode: 403) =>
                  'Administrator MFA authorization is required.',
                _ => 'Storage inspection could not be completed.',
              },
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showHistory(String id) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final value = await _repo.history(id);
      if (mounted) setState(() => _history = value);
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Quarantine history is unavailable.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final report = _inspection;
    return Scaffold(
      appBar: AppBar(title: const Text('Private storage review')),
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
                label: Text('UTC day: $_date'),
              ),
              FilterChip(
                label: const Text('Record logical quarantine'),
                selected: _record,
                onSelected:
                    _busy
                        ? null
                        : (v) => setState(() {
                          _record = v;
                          _cursor = null;
                        }),
              ),
              FilledButton.icon(
                onPressed: _busy ? null : () => _inspect(),
                icon: const Icon(Icons.inventory_2_outlined),
                label: const Text('Start inspection'),
              ),
              if (_cursor != null)
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _inspect(resume: true),
                  icon: const Icon(Icons.navigate_next),
                  label: const Text('Resume next page'),
                ),
            ],
          ),
          const SizedBox(height: 10),
          const Text(
            'Object references and cursors are opaque. Logical quarantine is not physical deletion, and no deletion control is provided.',
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.all(12),
              child: LinearProgressIndicator(),
            ),
          if (_error != null)
            Text(
              _error!,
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
                    Text('Scope: ${report.scope}'),
                    Text('Ignored: ${report.ignored}'),
                    Text('Quarantine recorded: ${report.quarantineRecorded}'),
                    Text('Deletion enabled: ${report.deletionEnabled}'),
                    if (report.truncated)
                      const Chip(label: Text('Incomplete inventory warning')),
                  ],
                ),
              ),
            ),
            if (report.objects.isEmpty)
              const Text('This page contained no reviewable objects.'),
            for (final item in report.objects)
              Card(
                child: ListTile(
                  title: Text(item.state.replaceAll('_', ' ')),
                  subtitle: SelectableText(
                    'Object: ${item.objectId}\nModified: ${item.modifiedAt.toLocal()}\nFirst observed: ${item.firstObservedAt?.toLocal() ?? 'Not recorded'}\nReview eligible: ${item.reviewDueAt?.toLocal() ?? 'Not scheduled'}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    tooltip: 'Transition history',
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
                      'Observation history',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SelectableText(
                      'Object: ${_history!.objectId}\nScope: ${_history!.scope}\nDay: ${_history!.day}\nProtected: ${_history!.protected}\nVersion: ${_history!.version}',
                    ),
                    const SizedBox(height: 8),
                    for (final event in _history!.events)
                      Text(
                        '${event['occurredAt']} · protected ${event['protected']} · previous ${event['previousVersion'] ?? 'none'}',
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
