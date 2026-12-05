import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../domain/privacy_models.dart';

typedef PrivacyReauthentication = ({String password, String confirmation});

Future<PrivacyReauthentication?> showPrivacySecretDialog(
  BuildContext context, {
  required bool deletion,
}) {
  String t(String en, String ta) => uiText(context, en, ta);
  var password = '';
  var confirmation = '';
  return showDialog<PrivacyReauthentication>(
    context: context,
    builder:
        (dialog) => AlertDialog(
          scrollable: true,
          title: Text(
            deletion
                ? t('Request account deletion', 'கணக்கு நீக்கத்தைக் கோரவும்')
                : t(
                  'Request personal data export',
                  'தனிப்பட்ட தரவு ஏற்றுமதியைக் கோரவும்',
                ),
          ),
          content: SizedBox(
            width: 440,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  deletion
                      ? t(
                        'Deletion is not immediate. It enters administrator review and remains disabled until approved safeguards exist.',
                        'நீக்கம் உடனடியாக நடக்காது. இது நிர்வாகி மதிப்பாய்வுக்கு செல்கிறது.',
                      )
                      : t(
                        'A private ZIP package will be generated for this account and will expire.',
                        'இந்தக் கணக்கிற்கான தனிப்பட்ட ZIP தொகுப்பு உருவாக்கப்பட்டு காலாவதியாகும்.',
                      ),
                ),
                const SizedBox(height: 16),
                TextField(
                  onChanged: (text) => password = text,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: t('Current password', 'தற்போதைய கடவுச்சொல்'),
                  ),
                ),
                if (deletion) ...[
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (text) => confirmation = text,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: t(
                        'Type DELETE MY ACCOUNT',
                        'DELETE MY ACCOUNT என உள்ளிடவும்',
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: Text(t('Cancel', 'ரத்து')),
            ),
            FilledButton(
              onPressed:
                  () => Navigator.pop(dialog, (
                    password: password,
                    confirmation: confirmation,
                  )),
              child: Text(
                deletion
                    ? t('Submit request', 'கோரிக்கையை அனுப்பு')
                    : t('Create export', 'ஏற்றுமதியை உருவாக்கு'),
              ),
            ),
          ],
        ),
  );
}

class PrivacyReceiptCard extends StatelessWidget {
  const PrivacyReceiptCard({
    super.key,
    required this.receipt,
    required this.busy,
    required this.onDownload,
    required this.onCancel,
  });
  final PrivacyReceipt receipt;
  final bool busy;
  final VoidCallback onDownload, onCancel;

  @override
  Widget build(BuildContext context) {
    String t(String en, String ta) => uiText(context, en, ta);
    final status = switch (receipt.status) {
      'ready' => t('Ready', 'தயார்'),
      'expired' => t('Expired', 'காலாவதி'),
      'pending_review' => t('Pending review', 'மதிப்பாய்வு நிலுவையில்'),
      'approved_hold' => t(
        'Approved hold — not deleted',
        'அங்கீகரிப்பு நிறுத்தம் — நீக்கப்படவில்லை',
      ),
      'approved_waiting' => t(
        'Approved · waiting period',
        'அங்கீகரிக்கப்பட்டது · காத்திருப்பு காலம்',
      ),
      'executing' => t('Deletion in progress', 'கணக்கு நீக்கம் நடைபெறுகிறது'),
      'completed' => t('Deletion completed', 'கணக்கு நீக்கம் முடிந்தது'),
      'failed' => t('Deletion failed', 'கணக்கு நீக்கம் தோல்வியடைந்தது'),
      _ => t('Cancelled', 'ரத்து செய்யப்பட்டது'),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  receipt.kind == 'export'
                      ? Icons.archive_outlined
                      : Icons.person_remove_outlined,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    receipt.kind == 'export'
                        ? t('Personal data export', 'தனிப்பட்ட தரவு ஏற்றுமதி')
                        : t(
                          'Account deletion request',
                          'கணக்கு நீக்கக் கோரிக்கை',
                        ),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            Chip(label: Text(status)),
            const SizedBox(height: 8),
            SelectableText('${t('Request', 'கோரிக்கை')}: ${receipt.id}'),
            Text(
              '${t('Requested', 'கோரப்பட்டது')}: ${receipt.requestedAt.toLocal()}',
            ),
            if (receipt.expiresAt != null)
              Text(
                '${t('Expires', 'காலாவதி')}: ${receipt.expiresAt!.toLocal()}',
              ),
            if (receipt.status == 'approved_waiting' &&
                receipt.executeAfterAt != null)
              Text(
                '${t('Waiting period ends', 'காத்திருப்பு காலம் முடியும் நேரம்')}: ${receipt.executeAfterAt!.toLocal()}',
              ),
            if (receipt.kind == 'deletion' &&
                !receipt.executionEnabled &&
                (receipt.status == 'approved_hold' ||
                    receipt.status == 'approved_waiting'))
              Text(
                t(
                  'Account deletion execution is disabled.',
                  'கணக்கு நீக்கத்தைச் செயல்படுத்துவது முடக்கப்பட்டுள்ளது.',
                ),
              ),
            Wrap(
              spacing: 10,
              children: [
                if (receipt.canDownload)
                  TextButton.icon(
                    onPressed: busy ? null : onDownload,
                    icon: const Icon(Icons.download),
                    label: Text(t('Download ZIP', 'ZIP பதிவிறக்கு')),
                  ),
                if (receipt.canCancel)
                  TextButton(
                    onPressed: busy ? null : onCancel,
                    child: Text(t('Cancel request', 'கோரிக்கையை ரத்து செய்')),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class PrivacyHistoryPager extends StatelessWidget {
  const PrivacyHistoryPager({
    super.key,
    required this.offset,
    required this.count,
    required this.pageSize,
    required this.busy,
    required this.onPage,
  });

  final int offset, count, pageSize;
  final bool busy;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    String t(String en, String ta) => uiText(context, en, ta);
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: offset == 0 || busy
              ? null
              : () => onPage((offset - pageSize).clamp(0, 1 << 30)),
          tooltip: t('Previous page', 'முந்தைய பக்கம்'),
          icon: const Icon(Icons.chevron_left),
        ),
        Flexible(
          child: Semantics(
            liveRegion: true,
            child: Text(
              count == 0
                  ? t('No results', 'முடிவுகள் இல்லை')
                  : '${offset + 1}–${offset + count}',
              textAlign: TextAlign.center,
            ),
          ),
        ),
        IconButton(
          onPressed: count < pageSize || busy
              ? null
              : () => onPage(offset + pageSize),
          tooltip: t('Next page', 'அடுத்த பக்கம்'),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
