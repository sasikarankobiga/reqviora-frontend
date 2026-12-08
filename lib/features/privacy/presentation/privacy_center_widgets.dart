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
                        'Deletion is not immediate. It requires your current password, independent administrator approval, and a 14-day waiting period. Shared project ownership must be accepted by an eligible recipient. Execution remains disabled until every safeguard is approved.',
                        'நீக்கம் உடனடியாக நடக்காது. தற்போதைய கடவுச்சொல், தனி நிர்வாகி ஒப்புதல் மற்றும் 14 நாள் காத்திருப்பு காலம் தேவை. பகிரப்பட்ட திட்ட உரிமையை தகுதியான பெறுநர் ஏற்க வேண்டும்.',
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

class DeletionReadinessCard extends StatelessWidget {
  const DeletionReadinessCard({
    super.key,
    required this.readiness,
    required this.hasActiveDeletion,
    required this.busy,
    required this.onPropose,
  });

  final DeletionReadiness readiness;
  final bool hasActiveDeletion, busy;
  final void Function(
    DeletionOwnedProject project,
    DeletionTransferCandidate candidate,
  )
  onPropose;

  @override
  Widget build(BuildContext context) {
    String t(String en, String ta) => uiText(context, en, ta);
    String blocker(String code) => switch (code) {
      'ownership_transfer_required' => t(
        'A shared project needs an accepted ownership transfer.',
        'பகிரப்பட்ட திட்டத்திற்கு ஏற்றுக்கொள்ளப்பட்ட உரிமை மாற்றம் தேவை.',
      ),
      'personal_project_cleanup_rules_unapproved' => t(
        'Personal-project cleanup rules still require approval.',
        'தனிப்பட்ட திட்டத் தூய்மைப்படுத்தல் விதிகளுக்கு இன்னும் ஒப்புதல் தேவை.',
      ),
      'ownership_transfer_rules_unapproved' ||
      'workspace_ownership_rules_unapproved' => t(
        'Shared project and workspace ownership rules still require approval.',
        'பகிரப்பட்ட திட்டம் மற்றும் பணியிட உரிமை விதிகளுக்கு இன்னும் ஒப்புதல் தேவை.',
      ),
      'billing_retention_rules_unapproved' => t(
        'Billing retention rules still require approval.',
        'பில்லிங் தக்கவைப்பு விதிகளுக்கு இன்னும் ஒப்புதல் தேவை.',
      ),
      'legal_hold_rules_unapproved' => t(
        'Legal-hold checks are not yet approved.',
        'சட்டத் தடைச் சரிபார்ப்புகள் இன்னும் அங்கீகரிக்கப்படவில்லை.',
      ),
      'provider_deletion_rules_unapproved' => t(
        'Provider-side deletion rules are not yet approved.',
        'வழங்குநர் தரப்பு நீக்க விதிகள் இன்னும் அங்கீகரிக்கப்படவில்லை.',
      ),
      'object_deletion_rules_unapproved' => t(
        'Per-object deletion and anonymization rules are not yet approved.',
        'ஒவ்வொரு பொருளுக்குமான நீக்கம் மற்றும் அடையாளநீக்க விதிகள் இன்னும் அங்கீகரிக்கப்படவில்லை.',
      ),
      'account_identity_not_eligible' => t(
        'Account identity must be verified and active.',
        'கணக்கு அடையாளம் சரிபார்க்கப்பட்டும் செயலில் இருந்தும் ஆக வேண்டும்.',
      ),
      _ => t(
        'An additional safeguard is required.',
        'கூடுதல் பாதுகாப்பு தேவை.',
      ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('Deletion readiness', 'நீக்கத் தயார்நிலை'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            if (readiness.blockingReasons.isEmpty)
              Text(
                t('No readiness blockers reported.', 'தயார்நிலை தடைகள் இல்லை.'),
              )
            else
              ...readiness.blockingReasons.map(
                (reason) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• ${blocker(reason)}'),
                ),
              ),
            for (final project in readiness.ownedProjects)
              if (project.shared) ...[
                const Divider(),
                Text(
                  project.projectName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  project.transferStatus == 'accepted'
                      ? t(
                        'Proposal accepted. Current ownership remains in place.',
                        'முன்மொழிவு ஏற்கப்பட்டது. தற்போதைய உரிமை தொடர்கிறது.',
                      )
                      : project.transferStatus == 'proposed'
                      ? t(
                        'Proposal awaiting recipient acceptance.',
                        'பெறுநரின் ஒப்புதலுக்காகக் காத்திருக்கிறது.',
                      )
                      : project.candidates.isEmpty
                      ? t(
                        'No eligible project member is available. Deletion is blocked.',
                        'தகுதியான திட்ட உறுப்பினர் இல்லை. நீக்கம் தடுக்கப்பட்டுள்ளது.',
                      )
                      : hasActiveDeletion
                      ? t(
                        'Choose an active project member. They must explicitly accept before ownership can be resolved.',
                        'செயலில் உள்ள திட்ட உறுப்பினரைத் தேர்ந்தெடுக்கவும். உரிமை தீர்க்கப்படுவதற்கு முன் அவர்கள் வெளிப்படையாக ஏற்க வேண்டும்.',
                      )
                      : t(
                        'Submit a deletion request before proposing a transfer.',
                        'உரிமை மாற்றத்தை முன்மொழிவதற்கு முன் நீக்கக் கோரிக்கையை அனுப்பவும்.',
                      ),
                ),
                if (project.transferStatus != 'accepted')
                  Wrap(
                    spacing: 8,
                    children: project.candidates
                        .map(
                          (candidate) => OutlinedButton(
                            onPressed:
                                busy || !hasActiveDeletion
                                    ? null
                                    : () => onPropose(project, candidate),
                            child: Text(
                              t(
                                'Propose ${candidate.displayName}',
                                '${candidate.displayName} ஐ முன்மொழி',
                              ),
                            ),
                          ),
                        )
                        .toList(growable: false),
                  ),
              ],
          ],
        ),
      ),
    );
  }
}

class IncomingOwnershipTransfersCard extends StatelessWidget {
  const IncomingOwnershipTransfersCard({
    super.key,
    required this.transfers,
    required this.busy,
    required this.onAccept,
  });
  final List<OwnershipTransferReceipt> transfers;
  final bool busy;
  final ValueChanged<OwnershipTransferReceipt> onAccept;

  @override
  Widget build(BuildContext context) {
    String t(String en, String ta) => uiText(context, en, ta);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t('Ownership transfer requests', 'உரிமை மாற்றக் கோரிக்கைகள்'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            Text(
              t(
                'Accept only if you are authorized to own and preserve the shared project.',
                'பகிரப்பட்ட திட்டத்தைச் சொந்தமாக வைத்துப் பாதுகாக்க உங்களுக்கு அதிகாரம் இருந்தால் மட்டும் ஏற்கவும்.',
              ),
            ),
            for (final transfer in transfers)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(transfer.projectName),
                trailing: FilledButton(
                  onPressed: busy ? null : () => onAccept(transfer),
                  child: Text(t('Accept', 'ஏற்கவும்')),
                ),
              ),
          ],
        ),
      ),
    );
  }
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
      'rejected' => t('Request declined', 'கோரிக்கை நிராகரிக்கப்பட்டது'),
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
            if (receipt.status == 'failed')
              Text(
                t(
                  'We could not finish deleting your account. Contact support with the request ID.',
                  'உங்கள் கணக்கை நீக்க முடியவில்லை. கோரிக்கை அடையாளத்துடன் ஆதரவை அணுகவும்.',
                ),
              ),
            if (receipt.status == 'rejected')
              Text(
                t(
                  'An administrator declined this request. Contact support with the request ID if you have questions.',
                  'நிர்வாகி இந்தக் கோரிக்கையை நிராகரித்தார். கேள்விகள் இருந்தால் கோரிக்கை அடையாளத்துடன் ஆதரவை அணுகவும்.',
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
          onPressed:
              offset == 0 || busy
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
          onPressed:
              count < pageSize || busy ? null : () => onPage(offset + pageSize),
          tooltip: t('Next page', 'அடுத்த பக்கம்'),
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
