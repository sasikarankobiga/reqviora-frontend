part of 'studio_ai_prompt.dart';

String _localizedAiStatus(BuildContext context, String message) {
  if (Localizations.maybeLocaleOf(context)?.languageCode != 'ta') {
    return message;
  }
  const translations = <String, String>{
    'Previous AI job found. Resume to retrieve its status and suggestions.':
        'முந்தைய AI பணி கிடைத்தது. நிலை மற்றும் பரிந்துரைகளைப் பெற தொடரவும்.',
    'Reviewed suggestions saved.':
        'மதிப்பாய்வு செய்த பரிந்துரைகள் சேமிக்கப்பட்டன.',
    'Save failed; review draft status.':
        'சேமிக்க முடியவில்லை; வரைவு நிலையைச் சரிபார்க்கவும்.',
    'Job cancelled.':
        'பணி ரத்து செய்யப்பட்டது.',
    'Cancellation requested; check job status.':
        'ரத்து செய்யக் கோரப்பட்டது; பணி நிலையைச் சரிபார்க்கவும்.',
    'Preparing authenticated request…':
        'அங்கீகரிக்கப்பட்ட கோரிக்கை தயாராகிறது…',
    'Project context changed. Review the latest draft before requesting AI suggestions.':
        'திட்டத் தகவல் மாறியது. AI பரிந்துரைகளைக் கோரும் முன் சமீபத்திய வரைவை மதிப்பாய்வு செய்யவும்.',
    'Project context exceeds the provider limit. Shorten the project brief or prompt.':
        'திட்டத் தகவல் வழங்குநரின் வரம்பை மீறுகிறது. திட்ட விளக்கம் அல்லது வழிமுறையைக் குறைக்கவும்.',
    'Unable to protect the request identity. No new AI request was sent.':
        'கோரிக்கை அடையாளத்தைப் பாதுகாக்க முடியவில்லை. புதிய AI கோரிக்கை அனுப்பப்படவில்லை.',
    'Draft changed while AI was running. Resume the saved job to review its suggestions.':
        'AI இயங்கும்போது வரைவு மாறியது. பரிந்துரைகளை மதிப்பாய்வு செய்ய சேமித்த பணியைத் தொடரவும்.',
    'Job still pending. Resume the same job to check its status.':
        'பணி இன்னும் முடிவடையவில்லை. நிலையைச் சரிபார்க்க அதே பணியைத் தொடரவும்.',
    'Job received, but recovery storage could not be confirmed. Keep this page open and resume the job.':
        'பணி பெறப்பட்டது; மீட்பு சேமிப்பை உறுதிப்படுத்த முடியவில்லை. இந்தப் பக்கத்தைத் திறந்தபடி வைத்துப் பணியைத் தொடரவும்.',
    'Select a screen before accepting a feature.':
        'அம்சத்தை ஏற்கும் முன் ஒரு திரையைத் தேர்ந்தெடுக்கவும்.',
    'Suggestion accepted locally. Save reviewed suggestions to persist.':
        'பரிந்துரை ஏற்கப்பட்டது. நிரந்தரமாகச் சேமிக்க மதிப்பாய்வு செய்த பரிந்துரைகளைச் சேமிக்கவும்.',
    'Request timed out or disconnected. Check status before retrying.':
        'கோரிக்கை நேரம் முடிந்தது அல்லது இணைப்பு துண்டிக்கப்பட்டது. மீண்டும் முயலும் முன் நிலையைச் சரிபார்க்கவும்.',
    'Your session expired. Sign in again.':
        'உங்கள் அமர்வு காலாவதியானது. மீண்டும் உள்நுழையவும்.',
    'Check your project edit permission.':
        'திட்டத்தைத் திருத்தும் அனுமதியைச் சரிபார்க்கவும்.',
    'This operation or design is not available on the connected backend.':
        'இணைக்கப்பட்ட பின்தளத்தில் இந்தச் செயல்பாடு கிடைக்கவில்லை.',
    'Draft conflict. Reopen and compare the latest saved draft.':
        'வரைவு முரண்பாடு. மீண்டும் திறந்து சமீபத்திய சேமித்த வரைவை ஒப்பிடவும்.',
    'Provider quota or rate limit reached. Try again later.':
        'வழங்குநரின் பயன்பாட்டு வரம்பு எட்டப்பட்டது. பின்னர் மீண்டும் முயலவும்.',
    'The provider is not configured or is unavailable.':
        'வழங்குநர் கட்டமைக்கப்படவில்லை அல்லது தற்போது கிடைக்கவில்லை.',
    'Invalid or unavailable AI response. No result was applied.':
        'AI பதில் தவறானது அல்லது கிடைக்கவில்லை. எந்த முடிவும் பயன்படுத்தப்படவில்லை.',
  };
  final failure = RegExp(r'^AI request failed \(HTTP (\d+)\)\. No result was applied\.$').firstMatch(message);
  if (failure != null) {
    return 'AI கோரிக்கை தோல்வியடைந்தது (HTTP ${failure.group(1)}). எந்த முடிவும் பயன்படுத்தப்படவில்லை.';
  }
  return translations[message] ?? message;
}
