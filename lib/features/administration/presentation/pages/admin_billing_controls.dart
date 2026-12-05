part of 'admin_billing_page.dart';

extension _BillingControls on _AdminBillingPageState {
  Widget _paymentMetadata(AdminPaymentItem item) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _line(_t('Payment ID', 'கட்டண அடையாளம்'), item.paymentId),
      _line(_t('Order reference', 'ஆர்டர் குறிப்பு'), item.orderReference),
      _line(_t('Project ID', 'திட்ட அடையாளம்'), item.projectId),
      _line(_t('Payer ID', 'செலுத்துபவர் அடையாளம்'), item.payerId),
      _line(
        _t('Amount', 'தொகை'),
        '${item.amount.toStringAsFixed(2)} ${item.currency}',
      ),
      _line(_t('Status', 'நிலை'), _billingStatus(item.status)),
      _line(_t('Created', 'உருவாக்கப்பட்டது'), _date(item.createdAt)),
      _line(_t('Updated', 'புதுப்பிக்கப்பட்டது'), _date(item.updatedAt)),
    ],
  );
  Widget _line(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SelectableText('$label: $value'),
  );

  Widget _filters() => Column(
    children: [
      if (!_refundMode)
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            SizedBox(
              width: 340,
              child: TextField(
                key: const ValueKey('billing-project-filter'),
                controller: _project,
                enabled: !_busy,
                decoration: InputDecoration(
                  labelText: _t(
                    'Project ID (optional)',
                    'திட்ட அடையாளம் (விருப்பம்)',
                  ),
                ),
              ),
            ),
            DropdownButton<AdminPaymentStatus>(
              value: _status,
              onChanged:
                  _busy
                      ? null
                      : (value) => _refreshBilling(() => _status = value!),
              items:
                  AdminPaymentStatus.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(_billingStatus(value.name)),
                        ),
                      )
                      .toList(),
            ),
            DropdownButton<AdminBillingCurrency>(
              value: _currency,
              onChanged:
                  _busy
                      ? null
                      : (value) => _refreshBilling(() => _currency = value!),
              items:
                  AdminBillingCurrency.values
                      .map(
                        (value) => DropdownMenuItem(
                          value: value,
                          child: Text(
                            value.name == 'all'
                                ? _t('All', 'அனைத்தும்')
                                : value.name.toUpperCase(),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ],
        ),
      TextField(
        key: const ValueKey('admin-billing-code'),
        controller: _code,
        enabled: !_busy,
        obscureText: true,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6),
        ],
        decoration: InputDecoration(
          labelText: _t(
            'Fresh administrator MFA code',
            'புதிய நிர்வாகி MFA குறியீடு',
          ),
        ),
      ),
      FilledButton.icon(
        key: const ValueKey('admin-billing-load'),
        onPressed: _busy ? null : () => _load(),
        icon: const Icon(Icons.refresh),
        label: Text(_t('Verify and load', 'உறுதிப்படுத்தி ஏற்று')),
      ),
    ],
  );

  Widget _summaryCards() {
    final summary = _summary;
    if (summary == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          summary.sandbox
              ? _t('Sandbox metrics', 'Sandbox அளவீடுகள்')
              : _t('Billing metrics', 'பில்லிங் அளவீடுகள்'),
          style: Theme.of(context).textTheme.titleLarge,
        ),
        for (final item in summary.currencies)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Wrap(
                spacing: 18,
                runSpacing: 8,
                children: [
                  Text(
                    item.currency,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text('${_t('Total', 'மொத்தம்')}: ${item.totalOrders}'),
                  Text(
                    '${_t('Successful', 'வெற்றி')}: ${item.successfulOrders}',
                  ),
                  Text('${_t('Pending', 'நிலுவை')}: ${item.pendingOrders}'),
                  Text('${_t('Failed', 'தோல்வி')}: ${item.failedOrders}'),
                  Text('${_t('Cancelled', 'ரத்து')}: ${item.cancelledOrders}'),
                  Text(
                    '${_t('Chargebacks', 'திரும்பப்பெறல்கள்')}: ${item.chargebackOrders}',
                  ),
                  Text(
                    '${_t('Successful amount', 'வெற்றி தொகை')}: ${item.successfulOrderAmount.toStringAsFixed(2)} ${item.currency}',
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _billingStatus(String status) {
    return switch (status.toLowerCase()) {
      'all' => _t('All', 'அனைத்தும்'),
      'pending' => _t('Pending', 'நிலுவையில்'),
      'succeeded' => _t('Succeeded', 'வெற்றி'),
      'failed' => _t('Failed', 'தோல்வி'),
      'cancelled' => _t('Cancelled', 'ரத்து செய்யப்பட்டது'),
      'chargedback' => _t('Charged back', 'கட்டணம் திரும்பப்பெறப்பட்டது'),
      'requested' => _t('Requested', 'கோரப்பட்டது'),
      'reviewed' => _t('Reviewed', 'மதிப்பாய்வு செய்யப்பட்டது'),
      'rejected' => _t('Rejected', 'நிராகரிக்கப்பட்டது'),
      _ => status,
    };
  }

  String _billingBoolean(bool value) =>
      value ? _t('Yes', 'ஆம்') : _t('No', 'இல்லை');
}
