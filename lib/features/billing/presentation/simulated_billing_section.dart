import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../l10n/language_settings.dart';
import '../data/billing_repository.dart';
import '../domain/billing_models.dart';
import '../domain/simulated_payment.dart';
import 'billing_widgets.dart';

class SimulatedBillingSection extends StatefulWidget {
  const SimulatedBillingSection({
    super.key,
    required this.projectId,
    required this.price,
    required this.repository,
    required this.entitled,
    required this.onRecorded,
  });

  final String projectId;
  final String price;
  final BillingRepository repository;
  final bool entitled;
  final VoidCallback onRecorded;

  @override
  State<SimulatedBillingSection> createState() =>
      _SimulatedBillingSectionState();
}

class _SimulatedBillingSectionState extends State<SimulatedBillingSection> {
  var _payments = <SimulatedPayment>[];
  String _card = 'approved';
  String? _attempt;
  String? _receipt;
  bool _busy = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _run(_load);
  }

  Future<void> _load() async {
    final payments = await widget.repository.simulatedHistory(widget.projectId);
    if (mounted) setState(() => _payments = payments);
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      await operation();
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkout() => _run(() async {
    final result = await widget.repository.simulate(
      widget.projectId,
      _attempt ??= const Uuid().v4(),
      _card,
    );
    if (!mounted) return;
    setState(() {
      _attempt = null;
      _receipt = null;
      _payments = [result, ..._payments.where((row) => row.id != result.id)];
    });
    widget.onRecorded();
    await _load();
  });

  Future<void> _showReceipt(SimulatedPayment payment) => _run(() async {
    final receipt = await widget.repository.simulatedReceipt(payment);
    if (mounted) setState(() => _receipt = receipt);
  });

  @override
  Widget build(BuildContext context) {
    String t(String en, String ta) => uiText(context, en, ta);
    final paid =
        widget.entitled ||
        _payments.any((payment) => payment.status == PaymentStatus.succeeded);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('Simulated card checkout', 'உருவக அட்டை கட்டணம்'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            Text(
              t(
                'Test cards only. No money is charged.',
                'சோதனை அட்டைகள் மட்டும். பணம் வசூலிக்கப்படாது.',
              ),
            ),
            Text('USD ${widget.price}'),
            if (paid)
              Text(
                t(
                  'Simulated project entitlement active',
                  'உருவக திட்ட உரிமை செயலில் உள்ளது',
                ),
              )
            else ...[
              DropdownButtonFormField<String>(
                key: const ValueKey('simulation-test-card'),
                initialValue: _card,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: t('Test card', 'சோதனை அட்டை'),
                ),
                items: [
                  DropdownMenuItem(
                    value: 'approved',
                    child: Text(
                      t('Approved test card', 'ஏற்கப்பட்ட சோதனை அட்டை'),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'declined',
                    child: Text(
                      t('Declined test card', 'நிராகரிக்கப்பட்ட சோதனை அட்டை'),
                    ),
                  ),
                  DropdownMenuItem(
                    value: 'cancelled',
                    child: Text(
                      t('Cancel at checkout', 'கட்டணத்தில் ரத்து செய்'),
                    ),
                  ),
                ],
                onChanged:
                    _busy || _attempt != null
                        ? null
                        : (value) => setState(() => _card = value!),
              ),
              FilledButton(
                key: const ValueKey('simulation-confirm'),
                onPressed: _busy ? null : _checkout,
                child: Text(
                  _attempt == null
                      ? t('Confirm simulation', 'உருவகத்தை உறுதிப்படுத்து')
                      : t('Retry simulation', 'உருவகத்தை மீண்டும் முயல்'),
                ),
              ),
            ],
            if (_busy) const LinearProgressIndicator(),
            if (_failed)
              Semantics(
                liveRegion: true,
                child: Text(
                  t(
                    'Unable to load or confirm the simulation. Retry or refresh.',
                    'உருவகத்தை ஏற்ற அல்லது உறுதிப்படுத்த முடியவில்லை. மீண்டும் முயலவும்.',
                  ),
                ),
              ),
            Text(
              t('Simulated transaction history', 'உருவக பரிவர்த்தனை வரலாறு'),
            ),
            for (final payment in _payments)
              ListTile(
                title: Text(
                  '${billingStatusLabel(context, payment.status)} · USD ${payment.amount.toStringAsFixed(2)}',
                ),
                subtitle: Text(payment.reference),
                trailing:
                    payment.status == PaymentStatus.succeeded
                        ? TextButton(
                          onPressed: _busy ? null : () => _showReceipt(payment),
                          child: Text(
                            t('View simulated receipt', 'உருவக ரசீதைப் பார்'),
                          ),
                        )
                        : null,
              ),
            if (_receipt case final receipt?)
              SelectableText(
                t('Simulated receipt · $receipt', 'உருவக ரசீது · $receipt'),
                key: const ValueKey('simulation-receipt'),
              ),
            TextButton(
              onPressed: _busy ? null : () => _run(_load),
              child: Text(
                t('Refresh simulated history', 'உருவக வரலாற்றைப் புதுப்பி'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
