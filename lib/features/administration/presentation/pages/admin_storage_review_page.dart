import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import 'admin_storage_review_labels.dart';
import '../../../projects/application/projects_providers.dart';
import '../../data/repositories/admin_release_repository.dart';
import '../../domain/admin_release_models.dart';

part 'admin_storage_review_view.dart';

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
              title: Text(
                uiText(
                  context,
                  'Record logical quarantine observations?',
                  'தர்க்கரீதியான தனிமைப்படுத்தல் அவதானிப்புகளைப் பதிவு செய்யவா?',
                ),
              ),
              content: Text(
                uiText(
                  context,
                  'Objects remain in place. This records observations and starts or updates review waiting periods; it never physically deletes storage.',
                  'கோப்புகள் அதே இடத்தில் இருக்கும். ஆய்வு முடிவுகள் பதிவாகும். காத்திருக்கும் காலம் தொடங்கலாம் அல்லது புதுப்பிக்கப்படலாம். சேமிப்பிலிருந்து கோப்புகள் நீக்கப்படாது.',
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
                    uiText(
                      context,
                      'Record observations',
                      'அவதானிப்புகளைப் பதிவு செய்',
                    ),
                  ),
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

  void _refreshStorage(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) => _buildStorageReview(context);
}
