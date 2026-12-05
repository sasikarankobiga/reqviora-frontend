import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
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
            title: Text(
              uiText(
                context,
                'Place request on approved hold?',
                'கோரிக்கையை அங்கீகரிக்கப்பட்ட நிறுத்திவைப்பில் வைக்கவா?',
              ),
            ),
            content: Text(
              uiText(
                context,
                'This records approval only. It does not delete the account because execution remains disabled.',
                'இது அங்கீகாரத்தை மட்டும் பதிவு செய்கிறது. நீக்கச் செயல்பாடு முடக்கப்பட்டுள்ளதால் கணக்கு நீக்கப்படாது.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(uiText(context, 'Cancel', 'ரத்து செய்')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: Text(
                  uiText(context, 'Approve hold', 'நிறுத்திவைப்பை அங்கீகரி'),
                ),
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
    title: uiText(
      context,
      'Privacy deletion approvals',
      'தனியுரிமை நீக்க அங்கீகாரங்கள்',
    ),
    busy: _busy,
    error: _error == null ? null : _localizedPrivacyError(context, _error!),
    onRefresh: () => _load(_offset),
    child: Column(
      children: [
        Text(
          uiText(
            context,
            'Only pending requests are listed. Approval creates an approved_hold; no destructive execution action exists.',
            'நிலுவையிலுள்ள கோரிக்கைகள் மட்டுமே காட்டப்படும். அங்கீகாரம் நிறுத்திவைப்பு நிலையை உருவாக்கும். கணக்கை நீக்கும் செயல்பாடு இல்லை.',
          ),
        ),
        const SizedBox(height: 12),
        if (!_busy && _items.isEmpty)
          Text(
            uiText(
              context,
              'No pending deletion requests.',
              'நிலுவையிலுள்ள கணக்கு நீக்கக் கோரிக்கைகள் இல்லை.',
            ),
          ),
        for (final item in _items)
          Card(
            child: ListTile(
              title: SelectableText(item.userId),
              subtitle: Text(
                '${uiText(context, 'Requested', 'கோரப்பட்ட நேரம்')}: ${item.requestedAt.toLocal()}\n'
                '${uiText(context, 'Request', 'கோரிக்கை')}: ${item.id}\n'
                '${uiText(context, 'Status', 'நிலை')}: ${_privacyStatus(context, item.status)}',
              ),
              isThreeLine: true,
              trailing: FilledButton(
                onPressed: _busy ? null : () => _approve(item),
                child: Text(
                  uiText(context, 'Approve hold', 'நிறுத்திவைப்பை அங்கீகரி'),
                ),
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
              tooltip: uiText(context, 'Previous page', 'முந்தைய பக்கம்'),
              icon: const Icon(Icons.chevron_left),
            ),
            Text('${_offset + 1}–${_offset + _items.length}'),
            IconButton(
              onPressed:
                  _items.length < _limit || _busy
                      ? null
                      : () => _load(_offset + _limit),
              tooltip: uiText(context, 'Next page', 'அடுத்த பக்கம்'),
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

String _localizedPrivacyError(BuildContext context, String error) {
  const tamil = <String, String>{
    'Administrator MFA authorization is required.':
        'நிர்வாகி MFA அங்கீகாரம் அவசியம்.',
    'Pending deletion requests are unavailable.':
        'நிலுவையிலுள்ள நீக்கக் கோரிக்கைகளைப் பெற முடியவில்லை.',
    'The request changed. Refreshing is required.':
        'கோரிக்கை மாறியுள்ளது. மீண்டும் ஏற்ற வேண்டும்.',
    'Self-approval or this administrator action is prohibited.':
        'சுய அங்கீகாரம் அல்லது இந்த நிர்வாகச் செயல் அனுமதிக்கப்படவில்லை.',
    'Approval could not be completed.':
        'அங்கீகாரத்தை நிறைவு செய்ய முடியவில்லை.',
  };
  return uiText(context, error, tamil[error] ?? error);
}

String _privacyStatus(BuildContext context, String status) {
  switch (status) {
    case 'pending':
      return uiText(context, 'Pending', 'நிலுவையில்');
    case 'approved_hold':
      return uiText(
        context,
        'Approved hold',
        'அங்கீகரிக்கப்பட்ட நிறுத்திவைப்பு',
      );
    default:
      return status;
  }
}
