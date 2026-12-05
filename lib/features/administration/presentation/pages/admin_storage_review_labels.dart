import 'package:flutter/material.dart';

import '../../../../l10n/language_settings.dart';

String localizedPageError(BuildContext context, String error) {
  const tamil = <String, String>{
    'The inventory observation changed concurrently. Retry the same page.':
        'பட்டியல் அவதானிப்பு ஒரே நேரத்தில் மாற்றப்பட்டுள்ளது. அதே பக்கத்தில் மீண்டும் முயற்சிக்கவும்.',
    'The private storage provider is unavailable. The cursor is preserved for retry.':
        'தனிப்பட்ட சேமிப்பக சேவை கிடைக்கவில்லை. மீண்டும் முயற்சிப்பதற்கான இடம் பாதுகாக்கப்பட்டுள்ளது.',
    'Administrator MFA authorization is required.':
        'நிர்வாகி MFA அங்கீகாரம் அவசியம்.',
    'Storage inspection could not be completed.':
        'சேமிப்பக ஆய்வை முடிக்க முடியவில்லை.',
    'Quarantine history is unavailable.':
        'தனிமைப்படுத்தல் வரலாறு கிடைக்கவில்லை.',
  };
  return uiText(context, error, tamil[error] ?? error);
}

String storageLabel(BuildContext context, String label) {
  const tamil = <String, String>{
    'Scope': 'ஆய்வு வரம்பு',
    'Ignored': 'தவிர்க்கப்பட்டவை',
    'Quarantine recorded': 'தனிமைப்படுத்தல் பதிவு',
    'Deletion enabled': 'நீக்க அனுமதி',
    'Object': 'பொருள்',
    'Modified': 'மாற்றப்பட்ட நேரம்',
    'First observed': 'முதல் அவதானிப்பு',
    'Review eligible': 'மதிப்பாய்வுக்குத் தகுதியான நேரம்',
    'Not recorded': 'பதிவு செய்யப்படவில்லை',
    'Not scheduled': 'திட்டமிடப்படவில்லை',
    'Day': 'நாள்',
    'Protected': 'பாதுகாக்கப்பட்டது',
    'Version': 'பதிப்பு',
    'Previous': 'முந்தைய பதிப்பு',
    'None': 'இல்லை',
    'Incomplete inventory warning': 'முழுமையற்ற பட்டியல் எச்சரிக்கை',
  };

  return uiText(context, label, tamil[label] ?? label);
}

String storageBoolean(BuildContext context, bool value) =>
    value ? uiText(context, 'Yes', 'ஆம்') : uiText(context, 'No', 'இல்லை');

String storageSafetyExplanation(BuildContext context) => uiText(
  context,
  'Object references and cursors are opaque. Logical quarantine is not physical deletion, and no deletion control is provided.',
  'பொருள் குறிப்புகளும் தொடர்ச்சி அடையாளங்களும் உள்ளக அடையாளங்கள். தர்க்கரீதியான தனிமைப்படுத்தல் என்பது கோப்புகளை நீக்குவது அல்ல. நீக்குவதற்கான கட்டுப்பாடு வழங்கப்படவில்லை.',
);

String storageState(BuildContext context, String state) {
  return switch (state) {
    'candidate' => uiText(context, 'Candidate', 'ஆய்வுக்குரிய பொருள்'),
    'quarantined' => uiText(context, 'Quarantined', 'தனிமைப்படுத்தப்பட்டது'),
    'review_eligible' => uiText(
      context,
      'Review eligible',
      'மதிப்பாய்வுக்குத் தகுதியானது',
    ),
    'referenced' => uiText(context, 'Referenced', 'பயன்பாட்டில் உள்ளது'),
    'protected_recent' => uiText(
      context,
      'Recently modified — protected',
      'சமீபத்தில் மாற்றப்பட்டது — பாதுகாக்கப்பட்டுள்ளது',
    ),
    'incomplete_inventory' => uiText(
      context,
      'Incomplete inventory',
      'முழுமையற்ற பொருள் பட்டியல்',
    ),
    _ => state.replaceAll('_', ' '),
  };
}
