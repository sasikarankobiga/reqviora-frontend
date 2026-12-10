import 'package:flutter/material.dart';

import '../../../l10n/language_settings.dart';
import '../domain/auth_error_message.dart';

/// Localizes known safe authentication messages at rendering time.
/// Does not expose raw exceptions or change backend status codes.
String localizedAuthError(BuildContext context, String message) {
  const translations = <String, String>{
    secureBackendRequiredMessage:
        'இந்த வெளியீட்டிற்கு பாதுகாப்பான HTTPS சேவையகம் தேவை. செயலியின் அமைப்பைச் சரிசெய்ய நிர்வாகியைத் தொடர்புகொள்ளவும்.',
    invalidBackendConfigurationMessage:
        'செயலியின் சேவையக முகவரி சரியாக அமைக்கப்படவில்லை. நிர்வாகியைத் தொடர்புகொள்ளவும்.',
    'Something went wrong. Please try again.':
        'ஏதோ தவறு ஏற்பட்டது. மீண்டும் முயற்சிக்கவும்.',
    'Cannot connect to the REQVIORA server. '
            'Please check your connection or contact the administrator.':
        'REQVIORA சேவையகத்துடன் இணைக்க முடியவில்லை. '
        'இணைப்பைச் சரிபார்க்கவும் அல்லது நிர்வாகியைத் தொடர்புகொள்ளவும்.',
    'The request could not be processed. '
            'Please review your details and try again.':
        'கோரிக்கையைச் செயலாக்க முடியவில்லை. '
        'உங்கள் விவரங்களைச் சரிபார்த்து மீண்டும் முயற்சிக்கவும்.',
    'Sign in was unsuccessful. '
            'Please check your credentials and account status.':
        'உள்நுழைவு தோல்வியடைந்தது. '
        'உள்நுழைவு விவரங்களையும் கணக்கு நிலையையும் சரிபார்க்கவும்.',
    emailVerificationRequiredMessage:
        'உள்நுழையும் முன் உங்கள் மின்னஞ்சலை உறுதிப்படுத்தவும். '
        'உங்கள் மின்னஞ்சலைச் சரிபார்க்கவும் அல்லது புதிய உறுதிப்படுத்தல் மின்னஞ்சலைக் கோரவும்.',
    'Your account does not have permission '
            'to complete this action.':
        'இந்தச் செயலை முடிக்க உங்கள் கணக்கிற்கு அனுமதி இல்லை.',
    'The requested authentication service '
            'is unavailable. Please contact the administrator.':
        'கோரப்பட்ட அங்கீகாரச் சேவை கிடைக்கவில்லை. '
        'நிர்வாகியைத் தொடர்புகொள்ளவும்.',
    'The request conflicts with an existing account or operation '
            '(HTTP 409). '
            'Try to sign in or resend the verification email. '
            'Contact support if the problem continues.':
        'ஏற்கனவே உள்ள கணக்கு அல்லது செயலுடன் கோரிக்கை முரண்படுகிறது '
        '(HTTP 409). உள்நுழையவும் அல்லது உறுதிப்படுத்தல் மின்னஞ்சலை '
        'மீண்டும் கோரவும். சிக்கல் தொடர்ந்தால் ஆதரவை அணுகவும்.',
    'Your account was created, but the verification email '
            'request could not be confirmed. Check your inbox first. '
            'Do not register again. Contact support if no email arrives.':
        'உங்கள் கணக்கு உருவாக்கப்பட்டது. ஆனால் உறுதிப்படுத்தல் '
        'மின்னஞ்சல் கோரிக்கையை உறுதிசெய்ய முடியவில்லை. '
        'முதலில் மின்னஞ்சலைச் சரிபார்க்கவும். மீண்டும் பதிவு செய்ய வேண்டாம். '
        'மின்னஞ்சல் கிடைக்காவிட்டால் ஆதரவை அணுகவும்.',
    'Too many requests. Please try again later.':
        'அதிக கோரிக்கைகள் அனுப்பப்பட்டுள்ளன. பின்னர் முயற்சிக்கவும்.',
    'The authentication server encountered a problem. '
            'Please try again later.':
        'அங்கீகாரச் சேவையகத்தில் சிக்கல் ஏற்பட்டுள்ளது. பின்னர் முயற்சிக்கவும்.',
  };

  final translated = translations[message];

  if (translated != null) {
    return uiText(context, message, translated);
  }

  final status = RegExp(
    r'^Authentication request failed \(HTTP (\d+)\)\. Please try again\.$',
  ).firstMatch(message);

  if (status != null) {
    return uiText(
      context,
      message,
      'அங்கீகாரக் கோரிக்கை தோல்வியடைந்தது '
      '(HTTP ${status.group(1)}). மீண்டும் முயற்சிக்கவும்.',
    );
  }

  return message;
}
