import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../projects/application/projects_providers.dart';
import '../../data/repositories/admin_release_repository.dart';
import '../../domain/admin_release_models.dart';

class AdminReconciliationPage extends ConsumerStatefulWidget {
  const AdminReconciliationPage({super.key});
  @override
  ConsumerState<AdminReconciliationPage> createState() =>
      _AdminReconciliationPageState();
}

class _AdminReconciliationPageState
    extends ConsumerState<AdminReconciliationPage> {
  late final AdminReleaseRepository _repo;
  final _project = TextEditingController();
  List<ReconciliationReport> _items = const [];
  int _offset = 0;
  bool _legacy = false, _busy = false;
  String? _error, _notice;
  static const _limit = 15;
  @override
  void initState() {
    super.initState();
    _repo = AdminReleaseRepository(ref.read(apiClientProvider));
  }

  @override
  void dispose() {
    _project.dispose();
    super.dispose();
  }

  Future<void> _load({int offset = 0, String? notice}) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = notice;
    });
    try {
      final rows = await _repo.reconciliation(
        projectId: _project.text.trim(),
        offset: offset,
        limit: _limit,
        legacy: _legacy,
      );
      if (mounted) {
        setState(() {
          _items = rows;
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
                      : 'Reconciliation reports are unavailable.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _apply(ReconciliationReport report, String action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final current = await _repo.reconciliationOrder(report.orderId);
      if (!mounted) return;
      if (report.revision != current.revision ||
          !current.availableActions.contains(action)) {
        setState(() => _busy = false);
        await _load(
          offset: _offset,
          notice: 'The order changed. Review its latest report.',
        );
        return;
      }
      await _confirmApply(current, action);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'The current order details could not be loaded.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmApply(ReconciliationReport report, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (d) => AlertDialog(
            title: const Text('Apply server-authorized reconciliation?'),
            content: Text(
              'Order ${report.orderNumber} · ${report.status}\n'
              'Action: ${action.replaceAll('_', ' ')}\n'
              'Findings: ${report.findings.join(', ')}\n\n'
              'The backend will recheck the evidence and revision.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: const Text('Apply'),
              ),
            ],
          ),
    );
    if (ok != true || !mounted) return;
    try {
      final code = await _repo.apply(report, action);
      if (mounted) {
        setState(() => _busy = false);
        await _load(
          offset: _offset,
          notice:
              code == 'already_applied'
                  ? 'This reconciliation was already applied.'
                  : 'Reconciliation applied by the backend.',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _error =
                  e is ApiException && e.statusCode == 409
                      ? 'Review required: the order changed or evidence is now ambiguous.'
                      : 'Reconciliation could not be applied.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Billing reconciliation')),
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
                decoration: const InputDecoration(
                  labelText: 'Project UUID (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            FilterChip(
              label: const Text('Legacy read-only'),
              selected: _legacy,
              onSelected: _busy ? null : (v) => setState(() => _legacy = v),
            ),
            FilledButton.icon(
              onPressed: _busy ? null : () => _load(),
              icon: const Icon(Icons.search),
              label: const Text('Load reports'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        const Text(
          'Only actions returned by the current server report are available. Legacy records are always review-only.',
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
        if (_notice != null)
          Text(
            _notice!,
            style: TextStyle(color: Theme.of(context).colorScheme.primary),
          ),
        if (!_busy && _items.isEmpty)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Text('No reconciliation reports loaded.'),
          ),
        for (final report in _items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${report.orderNumber} · ${report.status}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  SelectableText(
                    'Order: ${report.orderId}\nProject: ${report.projectId}',
                  ),
                  Text(
                    '${report.currency} ${report.legacy ? report.amountMinor : report.amountMinor / 100}',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Findings: ${report.findings.isEmpty ? 'None' : report.findings.join(', ')}',
                  ),
                  if (report.legacy)
                    const Chip(label: Text('Read-only legacy evidence')),
                  if (!report.legacy)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final action in report.availableActions)
                          FilledButton(
                            onPressed:
                                _busy ? null : () => _apply(report, action),
                            child: Text(action.replaceAll('_', ' ')),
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
                      : () =>
                          _load(offset: (_offset - _limit).clamp(0, 1 << 30)),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${_offset + 1}–${_offset + _items.length}'),
            IconButton(
              onPressed:
                  _items.length < _limit || _busy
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
