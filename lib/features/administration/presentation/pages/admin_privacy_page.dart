import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../projects/application/projects_providers.dart';
import '../../../privacy/domain/privacy_models.dart';
import '../../data/repositories/admin_release_repository.dart';

class AdminPrivacyPage extends ConsumerStatefulWidget {
  const AdminPrivacyPage({super.key});
  @override
  ConsumerState<AdminPrivacyPage> createState() => _AdminPrivacyPageState();
}

class _AdminPrivacyPageState extends ConsumerState<AdminPrivacyPage> {
  late final AdminReleaseRepository _repo;
  List<PrivacyReceipt> _items = const [];
  int _offset = 0;
  bool _busy = false;
  String? _error;
  static const _limit = 25;
  @override
  void initState() {
    super.initState();
    _repo = AdminReleaseRepository(ref.read(apiClientProvider));
    Future.microtask(() => _load(0));
  }

  Future<void> _load(int offset) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final page = await _repo.deletions(offset: offset, limit: _limit);
      if (mounted) {
        setState(() {
          _items = page.items;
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
                      : 'Pending deletion requests are unavailable.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _approve(PrivacyReceipt item) async {
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (d) => AlertDialog(
            title: const Text('Place request on approved hold?'),
            content: const Text(
              'This records approval only. It does not delete the account because execution remains disabled.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: const Text('Approve hold'),
              ),
            ],
          ),
    );
    if (ok != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await _repo.approve(item);
      if (mounted) {
        setState(() => _busy = false);
        await _load(_offset);
      }
    } catch (e) {
      if (mounted) {
        setState(
          () =>
              _error =
                  e is ApiException && e.statusCode == 409
                      ? 'The request changed. Refreshing is required.'
                      : e is ApiException && e.statusCode == 403
                      ? 'Self-approval or this administrator action is prohibited.'
                      : 'Approval could not be completed.',
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => _AdminScaffold(
    title: 'Privacy deletion approvals',
    busy: _busy,
    error: _error,
    onRefresh: () => _load(_offset),
    child: Column(
      children: [
        const Text(
          'Only pending requests are listed. Approval creates an approved_hold; no destructive execution action exists.',
        ),
        const SizedBox(height: 12),
        if (!_busy && _items.isEmpty)
          const Text('No pending deletion requests.'),
        for (final item in _items)
          Card(
            child: ListTile(
              title: SelectableText(item.userId),
              subtitle: Text(
                'Requested ${item.requestedAt.toLocal()}\nRequest ${item.id}\nStatus: ${item.status}',
              ),
              isThreeLine: true,
              trailing: FilledButton(
                onPressed: _busy ? null : () => _approve(item),
                child: const Text('Approve hold'),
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
                      : () => _load((_offset - _limit).clamp(0, 1 << 30)),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${_offset + 1}–${_offset + _items.length}'),
            IconButton(
              onPressed:
                  _items.length < _limit || _busy
                      ? null
                      : () => _load(_offset + _limit),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
      ],
    ),
  );
}

class _AdminScaffold extends StatelessWidget {
  const _AdminScaffold({
    required this.title,
    required this.busy,
    required this.child,
    required this.onRefresh,
    this.error,
  });
  final String title;
  final bool busy;
  final String? error;
  final Widget child;
  final Future<void> Function() onRefresh;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (busy) const LinearProgressIndicator(),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          child,
        ],
      ),
    ),
  );
}
