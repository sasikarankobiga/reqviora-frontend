import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import '../../../projects/application/projects_providers.dart';
import '../../data/repositories/admin_billing_repository.dart';
import '../../domain/admin_billing_models.dart';

part 'admin_billing_operations.dart';
part 'admin_billing_controls.dart';
part 'admin_billing_directory.dart';

class AdminBillingPage extends ConsumerStatefulWidget {
  const AdminBillingPage({super.key});
  @override
  ConsumerState<AdminBillingPage> createState() => _AdminBillingPageState();
}

class _AdminBillingPageState extends ConsumerState<AdminBillingPage> {
  final _code = TextEditingController();
  final _project = TextEditingController();
  final _transactionSearch = TextEditingController();
  late final AdminBillingRepository _repository;
  AdminPaymentStatus _status = AdminPaymentStatus.all;
  AdminBillingCurrency _currency = AdminBillingCurrency.all;
  AdminBillingSummary? _summary;
  AdminPaymentPage? _payments;
  AdminRefundPage? _refunds;
  bool _refundMode = false;
  bool _busy = false;
  String? _error;
  String? _notice;
  int _operation = 0;
  int _generation = authSession.generation;

  @override
  void initState() {
    super.initState();
    _repository = AdminBillingRepository(ref.read(apiClientProvider));
    authSession.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (_generation == authSession.generation) return;
    _generation = authSession.generation;
    _operation++;
    _code.clear();
    _project.clear();
    _transactionSearch.clear();
    if (mounted) {
      setState(() {
        _summary = null;
        _payments = null;
        _refunds = null;
        _busy = false;
        _error = null;
        _notice = null;
      });
    }
  }

  @override
  void dispose() {
    authSession.removeListener(_sessionChanged);
    _code.dispose();
    _project.dispose();
    _transactionSearch.dispose();
    super.dispose();
  }

  String _t(String en, String ta) => uiText(context, en, ta);
  String _date(DateTime value) => value.toLocal().toString();
  bool _current(int operation, int generation) =>
      mounted &&
      operation == _operation &&
      generation == authSession.generation &&
      authSession.authenticated;

  String _apiError(ApiException error) => switch (error.statusCode) {
    401 => _t(
      'Authentication or a fresh administrator MFA code is required.',
      'உள்நுழைவும் புதிய நிர்வாகி MFA குறியீடும் தேவை.',
    ),
    403 => _t(
      'Billing administration is not authorized.',
      'பில்லிங் நிர்வாகம் அனுமதிக்கப்படவில்லை.',
    ),
    404 => _t(
      'The payment or refund was not found.',
      'கட்டணம் அல்லது பணத்திருப்பல் கிடைக்கவில்லை.',
    ),
    409 => _t(
      'The refund was already reviewed or is no longer eligible.',
      'பணத்திருப்பல் ஏற்கனவே மதிப்பாய்வு செய்யப்பட்டது அல்லது தகுதியற்றது.',
    ),
    503 => _t(
      'Sandbox billing administration is unavailable on this backend.',
      'இந்த பின்தளத்தில் sandbox பில்லிங் நிர்வாகம் கிடைக்கவில்லை.',
    ),
    _ => _t(
      'Unable to complete the billing request.',
      'பில்லிங் கோரிக்கையை முடிக்க முடியவில்லை.',
    ),
  };

  void _refreshBilling(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) {
    if (isLocalDemo || !authSession.authenticated) {
      return Scaffold(
        appBar: AppBar(
          title: Text(_t('Billing administration', 'பில்லிங் நிர்வாகம்')),
        ),
        body: Center(
          child: Text(
            _t(
              'Authenticated administrator access is required.',
              'உள்நுழைந்த நிர்வாகி அணுகல் தேவை.',
            ),
          ),
        ),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _t('Sandbox billing administration', 'Sandbox பில்லிங் நிர்வாகம்'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            _t(
              'Development sandbox only. Refund reviews record workflow state and never transfer money.',
              'Development sandbox மட்டும். பணத்திருப்பல் மதிப்பாய்வுகள் பணிநிலையை மட்டும் பதிவு செய்கின்றன; பணம் பரிமாறாது.',
            ),
          ),
          const SizedBox(height: 12),
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(
                value: false,
                label: Text(_t('Payments', 'கட்டணங்கள்')),
                icon: const Icon(Icons.payments),
              ),
              ButtonSegment(
                value: true,
                label: Text(
                  _t('Refund reviews', 'பணத்திருப்பல் மதிப்பாய்வுகள்'),
                ),
                icon: const Icon(Icons.undo),
              ),
            ],
            selected: {_refundMode},
            onSelectionChanged:
                _busy
                    ? null
                    : (value) => setState(() {
                      _refundMode = value.single;
                      _error = null;
                      _notice = null;
                    }),
          ),
          const SizedBox(height: 16),
          _filters(),
          if (_busy) const LinearProgressIndicator(),
          if (_error != null)
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (_notice != null)
            Semantics(liveRegion: true, child: Text(_notice!)),
          if (!_refundMode) ...[
            _summaryCards(),
            _paymentDirectory(),
          ] else
            _refundDirectory(),
        ],
      ),
    );
  }
}
