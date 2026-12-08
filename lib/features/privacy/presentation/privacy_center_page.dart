import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/network/api_client.dart';
import '../../../l10n/language_settings.dart';
import '../../projects/application/projects_providers.dart';
import '../../workspace/application/workspace_providers.dart';
import '../data/privacy_repository.dart';
import '../domain/privacy_models.dart';
import 'privacy_center_widgets.dart';

class PrivacyCenterPage extends ConsumerStatefulWidget {
  const PrivacyCenterPage({super.key});
  @override
  ConsumerState<PrivacyCenterPage> createState() => _PrivacyCenterPageState();
}

class _PrivacyCenterPageState extends ConsumerState<PrivacyCenterPage> {
  late final PrivacyRepository _repository;
  List<PrivacyReceipt> _items = const [];
  DeletionReadiness? _readiness;
  List<OwnershipTransferReceipt> _incomingTransfers = const [];
  bool _busy = false;
  String? _error;
  bool _ownershipUnavailable = false;
  int _offset = 0;
  static const _limit = 25;

  @override
  void initState() {
    super.initState();
    _repository = PrivacyRepository(ref.read(apiClientProvider));
    Future.microtask(_load);
  }

  String _t(String en, String ta) => uiText(context, en, ta);

  Future<void> _load({int? offset}) async {
    if (!mounted || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final next = offset ?? _offset;
      final rows = await _repository.list(offset: next, limit: _limit);
      if (!mounted) return;
      setState(() {
        _items = rows;
        _offset = next;
      });
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    }
    try {
      final (readiness, incoming) =
          await (
            _repository.deletionReadiness(),
            _repository.incomingOwnershipTransfers(),
          ).wait;
      if (!mounted) return;
      setState(() {
        _readiness = readiness;
        _incomingTransfers = incoming;
        _ownershipUnavailable = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _readiness = null;
          _incomingTransfers = const [];
          _ownershipUnavailable = true;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _message(Object e) {
    if (e is ApiException) {
      return switch (e.statusCode) {
        403 => _t(
          'Your current password was not accepted.',
          'உங்கள் தற்போதைய கடவுச்சொல் ஏற்கப்படவில்லை.',
        ),
        409 => _t(
          'This request changed. Review its current status.',
          'இந்தக் கோரிக்கை மாறியுள்ளது. தற்போதைய நிலையைச் சரிபார்க்கவும்.',
        ),
        410 => _t(
          'This export has expired. Request a new package.',
          'இந்த ஏற்றுமதி காலாவதியானது. புதிய தொகுப்பைக் கோரவும்.',
        ),
        422 => _t(
          'This export needs reviewed support because it is too large.',
          'இந்த ஏற்றுமதி மிகப் பெரியதால் மதிப்பாய்வு ஆதரவு தேவை.',
        ),
        429 => _t(
          'Too many privacy requests. Try again later.',
          'அதிகமான தனியுரிமை கோரிக்கைகள். பின்னர் முயலவும்.',
        ),
        _ => _t(
          'The privacy request could not be completed.',
          'தனியுரிமை கோரிக்கையை முடிக்க முடியவில்லை.',
        ),
      };
    }
    return _t(
      'The response could not be verified.',
      'பதிலைச் சரிபார்க்க முடியவில்லை.',
    );
  }

  Future<void> _request({required bool deletion}) async {
    if (_busy) return;
    final value = await showPrivacySecretDialog(context, deletion: deletion);
    if (value == null || !mounted || _busy) return;
    final (:password, :confirmation) = value;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (deletion) {
        await _repository.requestDeletion(password, confirmation);
      } else {
        await _repository.requestExport(password);
      }
      if (mounted) {
        setState(() => _busy = false);
        await _load(offset: 0);
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _download(PrivacyReceipt item) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final bytes = await _repository.download(item.id);
      if (!mounted) return;
      ref
          .read(downloadPortProvider)
          .saveZip('reqviora-personal-data-${item.id}.zip', bytes);
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel(PrivacyReceipt item) async {
    if (_busy) return;
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (d) => AlertDialog(
            title: Text(
              _t(
                'Cancel deletion request?',
                'நீக்கக் கோரிக்கையை ரத்து செய்யவா?',
              ),
            ),
            content: Text(
              _t(
                'The request record and audit history will be preserved.',
                'கோரிக்கை பதிவும் தணிக்கை வரலாறும் பாதுகாக்கப்படும்.',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(_t('Keep request', 'கோரிக்கையை வைத்திரு')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: Text(_t('Cancel request', 'கோரிக்கையை ரத்து செய்')),
              ),
            ],
          ),
    );
    if (ok != true || !mounted || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.cancel(item);
      if (mounted) {
        setState(() => _busy = false);
        await _load(offset: 0);
      }
    } catch (e) {
      if (mounted && e is ApiException && e.statusCode == 409) {
        setState(() => _busy = false);
        await _load();
      }
      if (mounted && _error == null) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _proposeTransfer(
    DeletionOwnedProject project,
    DeletionTransferCandidate candidate,
  ) async {
    final requestId = _readiness?.activeRequestId;
    if (_busy || requestId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final deletion = await _repository.get(requestId);
      await _repository.proposeOwnershipTransfer(
        deletion: deletion,
        projectId: project.projectId,
        recipientId: candidate.userId,
      );
      if (mounted) {
        setState(() => _busy = false);
        await _load(offset: 0);
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _acceptTransfer(OwnershipTransferReceipt transfer) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _repository.acceptOwnershipTransfer(transfer);
      if (mounted) {
        setState(() => _busy = false);
        await _load(offset: 0);
      }
    } catch (e) {
      if (mounted) setState(() => _error = _message(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(_t('Privacy Center', 'தனியுரிமை மையம்')),
      leading: IconButton(
        onPressed: () => context.go('/account'),
        tooltip: _t('Back to account', 'கணக்கிற்குத் திரும்பு'),
        icon: const Icon(Icons.arrow_back),
      ),
      actions: [
        IconButton(
          onPressed: _busy ? null : () => _load(),
          tooltip: _t('Refresh requests', 'கோரிக்கைகளைப் புதுப்பி'),
          icon: const Icon(Icons.refresh),
        ),
        const LanguageSwitcher(),
      ],
    ),
    body: RefreshIndicator(
      onRefresh: () => _load(offset: 0),
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            _t('Your data rights', 'உங்கள் தரவு உரிமைகள்'),
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            _t(
              'Exports and deletion requests are account-scoped and require password reauthentication.',
              'ஏற்றுமதிகளும் நீக்கக் கோரிக்கைகளும் கணக்குடன் இணைக்கப்பட்டவை; கடவுச்சொல் மறுஉறுதிப்படுத்தல் தேவை.',
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _t(
              'Approved deletion requests have a 14-day waiting period. A scheduled deletion is not a completed deletion, and you may cancel until execution begins.',
              'அங்கீகரிக்கப்பட்ட நீக்கக் கோரிக்கைகளுக்கு 14 நாள் காத்திருப்பு காலம் உண்டு. திட்டமிடப்பட்ட நீக்கம் முடிந்த நீக்கம் அல்ல; செயலாக்கம் தொடங்கும் வரை ரத்து செய்யலாம்.',
            ),
          ),
          if (_readiness != null) ...[
            const SizedBox(height: 16),
            DeletionReadinessCard(
              readiness: _readiness!,
              hasActiveDeletion: _readiness!.activeRequestId != null,
              busy: _busy,
              onPropose: _proposeTransfer,
            ),
          ],
          if (_ownershipUnavailable)
            Text(
              _t(
                'Project ownership information is unavailable. Refresh to try again.',
                'திட்ட உரிமைத் தகவல் கிடைக்கவில்லை. மீண்டும் முயற்சிக்க புதுப்பிக்கவும்.',
              ),
            ),
          if (_incomingTransfers.isNotEmpty) ...[
            const SizedBox(height: 16),
            IncomingOwnershipTransfersCard(
              transfers: _incomingTransfers,
              busy: _busy,
              onAccept: _acceptTransfer,
            ),
          ],
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: _busy ? null : () => _request(deletion: false),
                icon: const Icon(Icons.archive_outlined),
                label: Text(
                  _t('Request data export', 'தரவு ஏற்றுமதியைக் கோரு'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: _busy ? null : () => _request(deletion: true),
                icon: const Icon(Icons.person_remove_outlined),
                label: Text(
                  _t('Request account deletion', 'கணக்கு நீக்கத்தைக் கோரு'),
                ),
              ),
              OutlinedButton.icon(
                onPressed: () => context.go('/policies'),
                icon: const Icon(Icons.policy_outlined),
                label: Text(_t('Policy Center', 'கொள்கை மையம்')),
              ),
            ],
          ),
          if (_busy)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: LinearProgressIndicator(),
            ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            ),
          const SizedBox(height: 22),
          Text(
            _t('Request history', 'கோரிக்கை வரலாறு'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 10),
          if (!_busy && _items.isEmpty)
            Text(
              _t(
                'No privacy requests yet.',
                'இன்னும் தனியுரிமை கோரிக்கைகள் இல்லை.',
              ),
            ),
          for (final item in _items)
            PrivacyReceiptCard(
              receipt: item,
              busy: _busy,
              onDownload: () => _download(item),
              onCancel: () => _cancel(item),
            ),
          PrivacyHistoryPager(
            offset: _offset,
            count: _items.length,
            pageSize: _limit,
            busy: _busy,
            onPage: (offset) => _load(offset: offset),
          ),
        ],
      ),
    ),
  );
}
