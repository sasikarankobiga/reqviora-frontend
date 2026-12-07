import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import 'admin_reconciliation_labels.dart';
import '../../../projects/application/projects_providers.dart';
import '../../data/repositories/admin_release_repository.dart';
import '../../domain/admin_release_models.dart';

part 'admin_reconciliation_view.dart';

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
            title: Text(
              uiText(
                context,
                'Apply server-authorized reconciliation?',
                'பின்தளம் அங்கீகரித்த ஒப்பாய்வைச் செயல்படுத்தவா?',
              ),
            ),
            content: Text(
              '${uiText(d, 'Order', 'ஆணை')} ${report.orderNumber} · ${reconciliationStatus(d, report.status)}\n'
              '${uiText(d, 'Action', 'செயல்')}: ${reconciliationCode(d, action)}\n'
              '${uiText(d, 'Findings', 'கண்டறிதல்கள்')}: ${reconciliationFindings(d, report.findings)}\n\n'
              '${uiText(d, 'The backend will recheck the evidence and revision.', 'பின்தளம் சான்றுகளையும் திருத்தப் பதிப்பையும் மீண்டும் சரிபார்க்கும்.')}',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(d, false),
                child: Text(uiText(context, 'Cancel', 'ரத்து செய்')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(d, true),
                child: Text(uiText(context, 'Apply', 'செயல்படுத்து')),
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

  void _refreshReconciliation(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) => _buildReconciliation(context);
}
