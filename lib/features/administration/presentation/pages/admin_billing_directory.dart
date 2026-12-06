part of 'admin_billing_page.dart';

extension _BillingDirectory on _AdminBillingPageState {
  Widget _paymentDirectory() {
    final page = _payments;
    if (page == null) return const SizedBox.shrink();
    final query = _transactionSearch.text.trim().toLowerCase();
    final visible =
        page.items
            .where(
              (item) =>
                  query.isEmpty ||
                  [
                    item.paymentId,
                    item.projectId,
                    item.orderReference,
                    item.status,
                    item.currency,
                    item.amount.toStringAsFixed(2),
                  ].any((value) => value.toLowerCase().contains(query)),
            )
            .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_t('Transactions', 'பரிவர்த்தனைகள்')}: ${page.total}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        TextField(
          key: const ValueKey('billing-current-page-search'),
          controller: _transactionSearch,
          enabled: !_busy,
          onChanged: (_) => _refreshBilling(() {}),
          decoration: InputDecoration(
            labelText: _t('Search current page', 'தற்போதைய பக்கத்தில் தேடு'),
            hintText: _t(
              'Order, payment, project or status',
              'ஆணை, கட்டணம், திட்டம் அல்லது நிலை',
            ),
            prefixIcon: const Icon(Icons.search),
            suffixIcon: IconButton(
              tooltip: _t('Clear search', 'தேடலை அழி'),
              onPressed:
                  _busy
                      ? null
                      : () => _refreshBilling(_transactionSearch.clear),
              icon: const Icon(Icons.clear),
            ),
          ),
        ),
        Text(
          _t(
            'Search applies only to loaded transactions on this page. Use server filters for other pages.',
            'இந்தப் பக்கத்தில் ஏற்றப்பட்ட பரிவர்த்தனைகளுக்கு மட்டும் தேடல் பொருந்தும். மற்ற பக்கங்களுக்கு பின்தள வடிகட்டிகளைப் பயன்படுத்தவும்.',
          ),
        ),
        if (visible.isEmpty)
          Text(
            _t('No matching transactions.', 'பொருந்தும் பரிவர்த்தனைகள் இல்லை.'),
          ),
        for (final item in visible)
          Card(
            child: ListTile(
              title: Text(
                '${item.amount.toStringAsFixed(2)} ${item.currency} · ${_billingStatus(item.status)}',
              ),
              subtitle: Text(
                '${item.simulated ? '${_t('Simulated', 'உருவகம்')} · ' : ''}'
                '${item.orderReference}\n${_t('Project', 'திட்டம்')}: ${item.projectId}',
              ),
              isThreeLine: true,
              onTap: _busy ? null : () => _details(item),
              trailing: const Icon(Icons.chevron_right),
            ),
          ),
        _pager(page.page, page.pageSize, page.total),
      ],
    );
  }

  Widget _refundDirectory() {
    final page = _refunds;
    if (page == null) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${_t('Refund requests', 'பணத்திருப்பல் கோரிக்கைகள்')}: ${page.total}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        if (page.items.isEmpty)
          Text(_t('No refund requests.', 'பணத்திருப்பல் கோரிக்கைகள் இல்லை.')),
        for (final item in page.items)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SelectableText(item.paymentId),
                  Text('${_t('Reason', 'காரணம்')}: ${item.reason}'),
                  Text(
                    '${_t('Status', 'நிலை')}: ${_billingStatus(item.status)}',
                  ),
                  Text(
                    '${_t('Sandbox', 'Sandbox')}: ${_billingBoolean(item.sandbox)}',
                  ),
                  Text(
                    '${_t('Refund executed', 'பணத்திருப்பல் செயல்படுத்தப்பட்டது')}: ${_billingBoolean(item.refundExecuted)}',
                  ),
                  if (item.status == 'requested')
                    Wrap(
                      spacing: 8,
                      children: [
                        OutlinedButton(
                          onPressed:
                              _busy ? null : () => _review(item, 'rejected'),
                          child: Text(_t('Reject', 'நிராகரி')),
                        ),
                        FilledButton(
                          onPressed:
                              _busy ? null : () => _review(item, 'reviewed'),
                          child: Text(
                            _t('Record reviewed', 'மதிப்பாய்வைப் பதிவு செய்'),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        _pager(page.page, page.pageSize, page.total),
      ],
    );
  }

  Widget _pager(int page, int size, int total) => Wrap(
    spacing: 12,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      OutlinedButton(
        onPressed: _busy || page <= 1 ? null : () => _load(page - 1),
        child: Text(_t('Previous', 'முந்தையது')),
      ),
      Text('${_t('Page', 'பக்கம்')} $page'),
      OutlinedButton(
        onPressed: _busy || page * size >= total ? null : () => _load(page + 1),
        child: Text(_t('Next', 'அடுத்தது')),
      ),
    ],
  );
}
