part of 'admin_billing_page.dart';

extension _BillingOperations on _AdminBillingPageState {
  Future<void> _load([int page = 1, bool preserveNotice = false]) async {
    if (_busy || !authSession.authenticated || isLocalDemo) return;
    final code = _code.text.trim();
    _code.clear();
    final operation = ++_operation;
    final generation = authSession.generation;
    _refreshBilling(() {
      _busy = true;
      _error = null;
      if (!preserveNotice) _notice = null;
      if (_refundMode) {
        _refunds = null;
      } else {
        _summary = null;
        _payments = null;
      }
    });
    try {
      if (_refundMode) {
        final refunds = await _repository.refunds(code: code, page: page);
        if (!_current(operation, generation)) return;
        _refreshBilling(() => _refunds = refunds);
      } else {
        final project = _project.text.trim();
        final values = await Future.wait<Object>([
          _repository.summary(code),
          _repository.payments(
            code: code,
            page: page,
            projectId: project.isEmpty ? null : project,
            status: _status,
            currency: _currency,
          ),
        ]);
        if (!_current(operation, generation)) return;
        _refreshBilling(() {
          _summary = values[0] as AdminBillingSummary;
          _payments = values[1] as AdminPaymentPage;
        });
      }
    } on ArgumentError {
      if (_current(operation, generation)) {
        _refreshBilling(
          () =>
              _error = _t(
                'Enter a valid project ID and current six-digit MFA code.',
                'சரியான திட்ட அடையாளத்தையும் தற்போதைய ஆறு இலக்க MFA குறியீட்டையும் உள்ளிடவும்.',
              ),
        );
      }
    } on ApiException catch (error) {
      if (_current(operation, generation)) {
        _refreshBilling(() => _error = _apiError(error));
      }
    } on FormatException {
      if (_current(operation, generation)) {
        _refreshBilling(
          () =>
              _error = _t(
                'The server returned incompatible billing data.',
                'பின்தளம் பொருந்தாத பில்லிங் தரவை வழங்கியது.',
              ),
        );
      }
    } finally {
      if (_current(operation, generation)) _refreshBilling(() => _busy = false);
    }
  }

  Future<String?> _requestCode(String title) async {
    String code = '';

    return showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => StatefulBuilder(
            builder:
                (dialogContext, refresh) => AlertDialog(
                  title: Text(title),
                  content: TextFormField(
                    key: const ValueKey('billing-dialog-code'),
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    onChanged: (value) => refresh(() => code = value),
                    decoration: InputDecoration(
                      labelText: uiText(
                        dialogContext,
                        'Authenticator code',
                        'அங்கீகார குறியீடு',
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      child: Text(
                        uiText(dialogContext, 'Cancel', 'ரத்து செய்'),
                      ),
                    ),
                    FilledButton(
                      onPressed:
                          RegExp(r'^\d{6}$').hasMatch(code)
                              ? () => Navigator.pop(dialogContext, code)
                              : null,
                      child: Text(
                        uiText(dialogContext, 'Confirm', 'உறுதிப்படுத்து'),
                      ),
                    ),
                  ],
                ),
          ),
    );
  }

  Future<void> _details(AdminPaymentItem item) async {
    if (_busy || !authSession.authenticated || isLocalDemo) return;
    final generation = authSession.generation;
    final previousOperation = _operation;
    final code = await _requestCode(
      _t('Verify payment access', 'கட்டண அணுகலை உறுதிப்படுத்து'),
    );
    if (!mounted ||
        code == null ||
        _busy ||
        !_current(previousOperation, generation)) {
      return;
    }
    final operation = ++_operation;
    _refreshBilling(() {
      _busy = true;
      _error = null;
    });
    try {
      final details = await _repository.paymentDetails(item.paymentId, code);
      if (!mounted || !_current(operation, generation)) return;
      await showDialog<void>(
        context: context,
        builder:
            (dialogContext) => AlertDialog(
              title: Text(_t('Payment details', 'கட்டண விவரங்கள்')),
              content: SingleChildScrollView(child: _paymentMetadata(details)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(_t('Close', 'மூடு')),
                ),
              ],
            ),
      );
    } on ApiException catch (error) {
      if (_current(operation, generation)) {
        _refreshBilling(() => _error = _apiError(error));
      }
    } on ArgumentError {
      if (_current(operation, generation)) {
        _refreshBilling(
          () =>
              _error = _t(
                'Enter a current six-digit MFA code.',
                'தற்போதைய ஆறு இலக்க MFA குறியீட்டை உள்ளிடவும்.',
              ),
        );
      }
    } on FormatException {
      if (_current(operation, generation)) {
        _refreshBilling(
          () =>
              _error = _t(
                'The server returned incompatible billing data.',
                'பின்தளம் பொருந்தாத பில்லிங் தரவை வழங்கியது.',
              ),
        );
      }
    } finally {
      if (_current(operation, generation)) _refreshBilling(() => _busy = false);
    }
  }

  Future<void> _review(AdminRefundItem item, String decision) async {
    if (_busy || !authSession.authenticated || isLocalDemo) return;
    final generation = authSession.generation;
    final previousOperation = _operation;
    final code = await _requestCode(
      decision == 'reviewed'
          ? _t(
            'Record refund review?',
            'பணத்திருப்பல் மதிப்பாய்வைப் பதிவு செய்யவா?',
          )
          : _t(
            'Reject refund request?',
            'பணத்திருப்பல் கோரிக்கையை நிராகரிக்கவா?',
          ),
    );
    if (!mounted ||
        code == null ||
        _busy ||
        !_current(previousOperation, generation)) {
      return;
    }
    final operation = ++_operation;
    _refreshBilling(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final result = await _repository.reviewRefund(
        paymentId: item.paymentId,
        code: code,
        decision: decision,
      );
      if (!_current(operation, generation)) return;
      _refreshBilling(() {
        _busy = false;
        _notice =
            '${_t('Refund review recorded', 'பணத்திருப்பல் மதிப்பாய்வு பதிவு செய்யப்பட்டது')}: ${_billingStatus(result.status)}. '
            '${_t('No financial transfer was initiated.', 'பணப் பரிமாற்றம் தொடங்கப்படவில்லை.')}';
      });
      _code.text = code;
      await _load(_refunds?.page ?? 1, true);
    } on ApiException catch (error) {
      if (_current(operation, generation)) {
        _refreshBilling(() => _error = _apiError(error));
      }
    } on StateError {
      if (_current(operation, generation)) {
        _refreshBilling(
          () =>
              _error = _t(
                'This refund review is already in progress.',
                'இந்த பணத்திருப்பல் மதிப்பாய்வு ஏற்கனவே நடைபெறுகிறது.',
              ),
        );
      }
    } on ArgumentError {
      if (_current(operation, generation)) {
        _refreshBilling(
          () =>
              _error = _t(
                'Enter a current six-digit MFA code.',
                'தற்போதைய ஆறு இலக்க MFA குறியீட்டை உள்ளிடவும்.',
              ),
        );
      }
    } on FormatException {
      if (_current(operation, generation)) {
        _refreshBilling(
          () =>
              _error = _t(
                'The server returned incompatible billing data.',
                'பின்தளம் பொருந்தாத பில்லிங் தரவை வழங்கியது.',
              ),
        );
      }
    } finally {
      if (_current(operation, generation)) _refreshBilling(() => _busy = false);
    }
  }
}
