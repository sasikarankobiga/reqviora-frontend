import 'package:flutter/material.dart';

import '../../../l10n/language_settings.dart';

/// Localizes authentication notices in the currently selected language.
String localizedAuthNotice(BuildContext context, String message) {
  const translations = <String, String>{
    'Registration completed. Check your email for a '
            'verification link before signing in.':
        'பதிவு முடிந்தது. உள்நுழைவதற்கு முன் உறுதிப்படுத்தல் '
        'இணைப்பிற்கு உங்கள் மின்னஞ்சலைச் சரிபார்க்கவும்.',
    'Or continue with': 'அல்லது இதன் மூலம் தொடரவும்',
    'Google sign-in is not configured on this backend.':
        'இந்தப் பின்தளத்தில் Google உள்நுழைவு அமைக்கப்படவில்லை.',
    'If account creation was interrupted, check your email '
            'before submitting again.':
        'கணக்கு உருவாக்கம் இடைநிறுத்தப்பட்டிருந்தால், மீண்டும் '
        'சமர்ப்பிப்பதற்கு முன் உங்கள் மின்னஞ்சலைச் சரிபார்க்கவும்.',
    'Account created. A verification email was requested. '
            'Check your inbox and spam folder before signing in.':
        'கணக்கு உருவாக்கப்பட்டது. உறுதிப்படுத்தல் மின்னஞ்சல் '
        'கோரப்பட்டது. உள்நுழைவதற்கு முன் உங்கள் அஞ்சல் மற்றும் '
        'தேவையற்ற அஞ்சல் கோப்புறையைச் சரிபார்க்கவும்.',
    'Account created, but the email service could not accept '
            'the verification message. Use the resend form; do not '
            'register again.':
        'கணக்கு உருவாக்கப்பட்டது, ஆனால் மின்னஞ்சல் சேவையால் '
        'உறுதிப்படுத்தல் செய்தியை ஏற்க முடியவில்லை. மீண்டும் '
        'அனுப்பும் படிவத்தைப் பயன்படுத்தவும்; மீண்டும் பதிவு '
        'செய்ய வேண்டாம்.',
    'A new sign-in code was requested.':
        'புதிய உள்நுழைவுக் குறியீடு கோரப்பட்டது.',
    'Check your email for a sign-in code.':
        'உள்நுழைவுக் குறியீட்டிற்கு உங்கள் மின்னஞ்சலைப் பார்க்கவும்.',
    'Too many sign-in requests. Try again when the controls are enabled.':
        'அதிகமான உள்நுழைவு கோரிக்கைகள். பொத்தான்கள் செயல்படும்போது மீண்டும் முயலவும்.',
    'Enter the code from your administrator authenticator app.':
        'உங்கள் நிர்வாகி அங்கீகாரச் செயலியிலுள்ள குறியீட்டை உள்ளிடவும்.',
    'The code could not be verified. Check the code or request a new one.':
        'குறியீட்டை உறுதிப்படுத்த முடியவில்லை. சரிபார்க்கவும் அல்லது புதியதைக் கோரவும்.',
    'The sign-in code expired. Sign in again to request a new code.':
        'உள்நுழைவுக் குறியீடு காலாவதியானது. புதிய குறியீட்டைக் கோர மீண்டும் உள்நுழையவும்.',
    'The code is no longer valid. Sign in again to request a new one.':
        'குறியீடு இனி செல்லுபடியாகாது. புதிய குறியீட்டைக் கோர மீண்டும் உள்நுழையவும்.',
  };

  return uiText(context, message, translations[message] ?? message);
}
