import 'package:flutter/material.dart';

import '../../../../l10n/language_settings.dart';

String localizedPrivacyError(BuildContext context, String error) {
  const tamil = <String, String>{
    'Administrator MFA authorization is required.':
        'நிர்வாகி MFA அங்கீகாரம் அவசியம்.',
    'Pending deletion requests are unavailable.':
        'நிலுவையிலுள்ள நீக்கக் கோரிக்கைகளைப் பெற முடியவில்லை.',
    'The request changed. Refreshing is required.':
        'கோரிக்கை மாறியுள்ளது. மீண்டும் ஏற்ற வேண்டும்.',
    'Self-approval or this administrator action is prohibited.':
        'சுய அங்கீகாரம் அல்லது இந்த நிர்வாகச் செயல் அனுமதிக்கப்படவில்லை.',
    'Approval could not be completed.':
        'அங்கீகாரத்தை நிறைவு செய்ய முடியவில்லை.',
  };
  return uiText(context, error, tamil[error] ?? error);
}

String privacyStatus(BuildContext context, String status) => switch (status) {
  'pending_review' => uiText(
    context,
    'Pending review',
    'மதிப்பாய்வு நிலுவையில்',
  ),
  'approved_hold' => uiText(
    context,
    'Approved hold',
    'அங்கீகரிக்கப்பட்ட நிறுத்திவைப்பு',
  ),
  'approved_waiting' => uiText(
    context,
    'Approved waiting',
    'அங்கீகரிக்கப்பட்ட காத்திருப்பு நிலை',
  ),
  'executing' => uiText(context, 'Executing', 'செயலாக்கத்தில்'),
  'completed' => uiText(context, 'Completed', 'நிறைவடைந்தது'),
  'failed' => uiText(context, 'Failed', 'தோல்வி'),
  'cancelled' => uiText(context, 'Cancelled', 'ரத்து செய்யப்பட்டது'),
  _ => status,
};
