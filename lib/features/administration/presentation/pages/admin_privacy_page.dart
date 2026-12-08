import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import '../../../projects/application/projects_providers.dart';
import '../../../privacy/domain/privacy_models.dart';
import '../../data/repositories/admin_release_repository.dart';
import 'admin_privacy_labels.dart';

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
  PrivacyReceipt? _approved;
  bool _confirming = false;
  static const _limit = 25;
  @override
  void initState() {
    super.initState();
    _repo = AdminReleaseRepository(ref.read(apiClientProvider));
    Future.microtask(() => _load(0));
  }

  Future<void> _load(int offset) async {
    if (!mounted || _busy) return;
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

  Future<void> _review(PrivacyReceipt item, {required bool approve}) async {
    if (_busy || _confirming) return;
    setState(() => _confirming = true);
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (d) => AlertDialog(
            scrollable: true,
            title: Text(
              approve
                  ? _t(
                    'Approve deletion request?',
                    'நீக்கக் கோரிக்கையை அங்கீகரிக்கவா?',
                  )
                  : _t(
                    'Decline deletion request?',
                    'நீக்கக் கோரிக்கையை நிராகரிக்கவா?',
                  ),
            ),
            content: Text(
              approve
                  ? _t(
                    'Approval starts the waiting period. Account deletion execution is disabled.',
                    'அங்கீகாரம் காத்திருப்பு காலத்தைத் தொடங்கும். கணக்கு நீக்கச் செயலாக்கம் முடக்கப்பட்டுள்ளது.',
                  )
                  : _t(
                    'The requester will see this decision in the Privacy Center.',
                    'கோரிக்கையாளர் இந்த முடிவை தனியுரிமை மையத்தில் பார்ப்பார்.',
                  ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(_t('Cancel', 'ரத்து')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: Text(
                  approve
                      ? _t('Approve request', 'கோரிக்கையை அங்கீகரி')
                      : _t('Decline request', 'கோரிக்கையை நிராகரி'),
                ),
              ),
            ],
          ),
    );
    if (!mounted) return;
    setState(() => _confirming = false);
    if (ok != true || _busy) return;
    setState(() {
      _busy = true;
      _approved = null;
      _error = null;
    });
    try {
      final approved =
          approve ? await _repo.approve(item) : await _repo.reject(item);
      if (mounted) {
        setState(() {
          _busy = false;
          _approved = approved;
        });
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
                      : approve
                      ? 'Approval could not be completed.'
                      : _t(
                        'The request could not be declined.',
                        'கோரிக்கையை நிராகரிக்க முடியவில்லை.',
                      ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _t(String en, String ta) => uiText(context, en, ta);

  String _approvalText(PrivacyReceipt item) => switch (item.status) {
    'rejected' => _t('Request declined.', 'கோரிக்கை நிராகரிக்கப்பட்டது.'),
    'approved_hold' => _t(
      'Approved and on hold.',
      'அங்கீகரிக்கப்பட்டு நிறுத்தி வைக்கப்பட்டுள்ளது.',
    ),
    'approved_waiting' => _t(
      'Approved. A waiting period applies.',
      'அங்கீகரிக்கப்பட்டது. காத்திருப்பு காலம் பொருந்தும்.',
    ),
    _ => _t(
      'Latest request status: ${privacyStatus(context, item.status)}',
      'சமீபத்திய கோரிக்கை நிலை: ${privacyStatus(context, item.status)}',
    ),
  };

  @override
  Widget build(BuildContext context) => _AdminScaffold(
    title: _t('Privacy deletion approvals', 'தனியுரிமை நீக்க அங்கீகாரங்கள்'),
    busy: _busy,
    error: _error == null ? null : localizedPrivacyError(context, _error!),
    onRefresh: () => _load(_offset),
    child: Column(
      children: [
        Text(
          _t(
            'This queue lists requests awaiting review.',
            'மதிப்பாய்வுக்காகக் காத்திருக்கும் கோரிக்கைகள் இங்கு பட்டியலிடப்பட்டுள்ளன.',
          ),
        ),
        const SizedBox(height: 12),
        if (_approved case final approved?)
          Semantics(liveRegion: true, child: Text(_approvalText(approved))),
        if (_approved?.executionEnabled == false)
          Text(
            _t(
              'Account deletion execution is disabled.',
              'கணக்கு நீக்கத்தைச் செயல்படுத்துவது முடக்கப்பட்டுள்ளது.',
            ),
          ),
        if (!_busy && _items.isEmpty)
          Text(
            _t(
              'No pending deletion requests.',
              'நிலுவையிலுள்ள கணக்கு நீக்கக் கோரிக்கைகள் இல்லை.',
            ),
          ),
        for (final item in _items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(
                    '${_t('Account identifier', 'கணக்கு அடையாளம்')}: ${item.userId}',
                  ),
                  Text(
                    '${_t('Requested', 'கோரப்பட்டது')}: ${item.requestedAt.toLocal()}',
                  ),
                  SelectableText('${_t('Request', 'கோரிக்கை')}: ${item.id}'),
                  Text(
                    '${_t('Status', 'நிலை')}: ${privacyStatus(context, item.status)}',
                  ),
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton(
                        onPressed:
                            _busy || _confirming
                                ? null
                                : () => _review(item, approve: true),
                        child: Text(
                          _t('Approve request', 'கோரிக்கையை அங்கீகரி'),
                        ),
                      ),
                      OutlinedButton(
                        onPressed:
                            _busy || _confirming
                                ? null
                                : () => _review(item, approve: false),
                        child: Text(
                          _t('Decline request', 'கோரிக்கையை நிராகரி'),
                        ),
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
              tooltip: _t('Previous page', 'முந்தைய பக்கம்'),
              onPressed:
                  _offset == 0 || _busy
                      ? null
                      : () => _load((_offset - _limit).clamp(0, 1 << 30)),
              icon: const Icon(Icons.chevron_left),
            ),
            if (_items.isNotEmpty)
              Text('${_offset + 1}–${_offset + _items.length}'),
            IconButton(
              tooltip: _t('Next page', 'அடுத்த பக்கம்'),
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
          if (busy)
            LinearProgressIndicator(
              semanticsLabel: uiText(
                context,
                'Loading privacy requests',
                'தனியுரிமைக் கோரிக்கைகள் ஏற்றப்படுகின்றன',
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          child,
        ],
      ),
    ),
  );
}
