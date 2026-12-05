import 'package:flutter/material.dart';

import '../../../../l10n/language_settings.dart';

String localizedPageError(BuildContext context, String error) {
  const tamil = <String, String>{
    'Administrator MFA authorization is required.':
        'நிர்வாகி MFA அங்கீகாரம் அவசியம்.',
    'AI usage could not be loaded.': 'AI பயன்பாட்டுத் தகவலை ஏற்ற முடியவில்லை.',
  };
  return uiText(context, error, tamil[error] ?? error);
}
