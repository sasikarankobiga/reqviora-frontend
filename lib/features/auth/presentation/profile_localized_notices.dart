import 'package:flutter/material.dart';

import '../../../l10n/language_settings.dart';

/// Resolves account notices using the current application language.
String localizedProfileNotice(BuildContext context, String message) {
  const translations = <String, String>{
    'Profile updated.': 'சுயவிவரம் புதுப்பிக்கப்பட்டது.',
    'Email changed. Sign in with your new email address.':
        'மின்னஞ்சல் முகவரி மாற்றப்பட்டது. '
        'உங்கள் புதிய மின்னஞ்சல் முகவரியுடன் உள்நுழையவும்.',
    'Confirmation request accepted. Check your new email '
            'address for the confirmation link.':
        'உறுதிப்படுத்தல் கோரிக்கை ஏற்கப்பட்டது. '
        'உறுதிப்படுத்தல் இணைப்பிற்கு உங்கள் புதிய மின்னஞ்சலைச் சரிபார்க்கவும்.',
    'Your email will only change after you confirm '
            'the secure link sent to your new address.':
        'உங்கள் புதிய முகவரிக்கு அனுப்பப்பட்ட பாதுகாப்பான இணைப்பை '
        'உறுதிப்படுத்திய பின்னரே மின்னஞ்சல் முகவரி மாற்றப்படும்.',
  };

  return uiText(context, message, translations[message] ?? message);
}
