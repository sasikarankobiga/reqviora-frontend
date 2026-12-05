import 'package:flutter/material.dart';
import '../../../../l10n/language_settings.dart';

String reconciliationMessage(BuildContext context, String message) {
  const tamil = <String, String>{
    'Administrator MFA authorization is required.':
        'நிர்வாகி MFA அங்கீகாரம் அவசியம்.',
    'Reconciliation reports are unavailable.':
        'ஒப்பாய்வு அறிக்கைகளைப் பெற முடியவில்லை.',
    'The order changed. Review its latest report.':
        'ஆணை மாறியுள்ளது. சமீபத்திய அறிக்கையை மதிப்பாய்வு செய்யவும்.',
    'The current order details could not be loaded.':
        'தற்போதைய ஆணை விவரங்களை ஏற்ற முடியவில்லை.',
    'This reconciliation was already applied.':
        'இந்த ஒப்பாய்வு ஏற்கனவே செயல்படுத்தப்பட்டுள்ளது.',
    'Reconciliation applied by the backend.':
        'பின்தளம் ஒப்பாய்வைச் செயல்படுத்தியுள்ளது.',
    'Review required: the order changed or evidence is now ambiguous.':
        'மதிப்பாய்வு தேவை: ஆணை மாறியுள்ளது அல்லது சான்றுகள் தெளிவாக இல்லை.',
    'Reconciliation could not be applied.':
        'ஒப்பாய்வைச் செயல்படுத்த முடியவில்லை.',
  };

  return uiText(context, message, tamil[message] ?? message);
}

String reconciliationCode(BuildContext context, String code) {
  const tamil = <String, String>{
    'restore_missing_entitlement': 'விடுபட்ட திட்ட உரிமையை மீட்டமை',
    'revoke_reversed_entitlement':
        'திரும்பப்பெறப்பட்ட கட்டணத்தின் உரிமையை ரத்து செய்',
    'pending_payment': 'நிலுவைக் கட்டணம்',
    'pending_past_expiry': 'காலாவதியான நிலுவைக் கட்டணம்',
    'pending_refund': 'நிலுவைப் பணத்திருப்பல்',
    'legacy_evidence_limited': 'பழைய பதிவுகளின் சான்றுகள் குறைவாக உள்ளன',
    'missing_provider_reference': 'கட்டணச் சேவை குறிப்பு இல்லை',
    'missing_notification_evidence': 'அறிவிப்புச் சான்று இல்லை',
    'evidence_limit_exceeded': 'சான்றுகளின் வரம்பு மீறப்பட்டுள்ளது',
    'transaction_mismatch': 'பரிவர்த்தனை பொருந்தவில்லை',
    'duplicate_settlement_evidence': 'நகல் கட்டணத் தீர்வுச் சான்று',
    'inconsistent_pending_order': 'முரண்பட்ட நிலுவை ஆணை',
    'inconsistent_settlement': 'முரண்பட்ட கட்டணத் தீர்வு',
    'inconsistent_refund': 'முரண்பட்ட பணத்திருப்பல்',
    'inconsistent_dispute': 'முரண்பட்ட கட்டணத் தகராறு',
    'entitlement_assigned_elsewhere': 'உரிமை வேறு பதிவுக்கு வழங்கப்பட்டுள்ளது',
    'another_settled_order': 'மற்றொரு நிறைவடைந்த கட்டண ஆணை உள்ளது',
    'missing_active_entitlement': 'செயலில் உள்ள திட்ட உரிமை இல்லை',
    'active_entitlement_for_unsettled_order':
        'நிறைவடையாத கட்டணத்திற்கு செயலில் உள்ள உரிமை',
  };

  return uiText(
    context,
    code.replaceAll('_', ' '),
    tamil[code] ?? code.replaceAll('_', ' '),
  );
}

String reconciliationFindings(BuildContext context, List<String> findings) =>
    findings.map((code) => reconciliationCode(context, code)).join(', ');

String reconciliationStatus(BuildContext context, String status) {
  const tamil = <String, String>{
    'pending': 'நிலுவையில்',
    'processing': 'செயலாக்கத்தில்',
    'succeeded': 'வெற்றி',
    'failed': 'தோல்வி',
    'cancelled': 'ரத்து செய்யப்பட்டது',
    'refunded': 'பணம் திருப்பப்பட்டது',
    'disputed': 'கட்டணத் தகராறு',
    'chargedback': 'கட்டணம் திரும்பப்பெறப்பட்டது',
  };

  return uiText(context, status, tamil[status.toLowerCase()] ?? status);
}
