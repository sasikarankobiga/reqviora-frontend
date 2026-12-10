import 'package:flutter/material.dart';

import 'advanced_tamil_labels.dart';
import 'language_preference_stub.dart'
    if (dart.library.js_interop) 'language_preference_web.dart'
    as preference;
export 'advanced_tamil_labels.dart';

/// Application language only. Never changes backend contract values.
final appLocale = ValueNotifier<Locale>(const Locale('en'));
bool _appLocaleExplicitlySelected = false;

void selectAppLocale(Locale locale) {
  final language = locale.languageCode;
  if (!supportedAppLocales.any(
    (supported) => supported.languageCode == language,
  )) {
    return;
  }
  _appLocaleExplicitlySelected = true;
  appLocale.value = Locale(language);
  preference.saveLanguagePreference(language);
}

void restoreAppLocalePreference() {
  final saved = preference.readLanguagePreference();
  if (saved == 'en' || saved == 'ta') {
    _appLocaleExplicitlySelected = true;
    appLocale.value = Locale(saved!);
  }
}

void resetAppLocalePreference() {
  _appLocaleExplicitlySelected = false;
  appLocale.value = const Locale('en');
  preference.clearLanguagePreference();
}

Locale effectiveAppLocale(Locale selected, Iterable<Locale> systemLocales) {
  if (_appLocaleExplicitlySelected) return selected;
  return systemLocales.firstWhere(
    (locale) => supportedAppLocales.any(
      (supported) => supported.languageCode == locale.languageCode,
    ),
    orElse: () => selected,
  );
}

const supportedAppLocales = <Locale>[Locale('en'), Locale('ta')];

String uiText(BuildContext context, String english, String tamil) {
  final locale = Localizations.maybeLocaleOf(context);
  return locale?.languageCode == 'ta' ? tamil : english;
}

class LanguageSwitcher extends StatelessWidget {
  const LanguageSwitcher({super.key});

  @override
  Widget build(BuildContext context) {
    final current = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';

    final compact = MediaQuery.sizeOf(context).width < 600;
    final languageName = current == 'ta' ? 'தமிழ்' : 'English';

    return PopupMenuButton<String>(
      key: const ValueKey('app-language-switcher'),
      tooltip: uiText(context, 'Change language', 'மொழியை மாற்றவும்'),
      initialValue: current,
      onSelected: (value) {
        if (value == 'en' || value == 'ta') {
          selectAppLocale(Locale(value));
        }
      },
      itemBuilder:
          (_) => [
            for (final entry in const {'en': 'English', 'ta': 'தமிழ்'}.entries)
              PopupMenuItem(
                value: entry.key,
                child: Row(
                  children: [
                    Expanded(child: Text(entry.value)),
                    if (current == entry.key) const Icon(Icons.check, size: 18),
                  ],
                ),
              ),
          ],
      child: Semantics(
        label: uiText(
          context,
          'Current language: $languageName',
          'தற்போதைய மொழி: $languageName',
        ),
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.language, size: 18),
              const SizedBox(width: 6),
              Text(compact && current == 'en' ? 'EN' : languageName),
              const Icon(Icons.arrow_drop_down, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Translates known interface labels only.
/// Never use translated values as API identifiers.
String localizedLabel(BuildContext context, String value) {
  const tamilLabels = <String, String>{
    'Workspace / Create Project': 'பணியிடம் / புதிய திட்டம்',
    'Project setup': 'திட்ட அமைப்பு',
    'Create a new project': 'புதிய திட்டத்தை உருவாக்குங்கள்',
    'Start with the basics. You can refine these details inside Builder Step 01.':
        'அடிப்படைத் தகவல்களுடன் தொடங்குங்கள். முதல் படியில் அவற்றை மேம்படுத்தலாம்.',
    'Project details': 'திட்ட விவரங்கள்',
    'A simple, single-screen setup.': 'எளிய ஒரே திரை அமைப்பு.',
    'Project name *': 'திட்டப் பெயர் *',
    'Project name (required)': 'திட்டப் பெயர் (அவசியம்)',
    'e.g. Coffee Shop App': 'உதாரணம்: காபி கடை செயலி',
    'Enter a project name': 'திட்டப் பெயரை உள்ளிடுங்கள்',
    'Description': 'விளக்கம்',
    'What problem will your software solve?':
        'உங்கள் மென்பொருள் எந்தப் பிரச்சினையைத் தீர்க்கும்?',
    'Category / industry': 'வகை / தொழில்துறை',
    'Workspace': 'பணியிடம்',
    'Design target *': 'வடிவமைப்பு இலக்கு *',
    'Edit display name': 'காட்சிப் பெயரைத் திருத்து',
    'Remove profile image?': 'சுயவிவரப் படத்தை நீக்கவா?',
    'Edit profile': 'சுயவிவரத்தைத் திருத்து',
    'Upload image': 'படத்தைப் பதிவேற்று',
    'Remove image': 'படத்தை நீக்கு',
    'Cancel': 'ரத்து செய்',
    'Create project': 'திட்டத்தை உருவாக்கு',
    'Creating…': 'உருவாக்கப்படுகிறது…',
    'Software / SaaS': 'மென்பொருள் / SaaS',
    'Food & Beverage': 'உணவு மற்றும் பானங்கள்',
    'E-commerce': 'மின்னணு வணிகம்',
    'Education': 'கல்வி',
    'Healthcare': 'சுகாதாரம்',
    'Finance': 'நிதி',
    'Other': 'பிற',
    'Web': 'இணையம்',
    'Mobile': 'கையடக்கச் சாதனம்',
    'Desktop': 'கணினி',
    'Your idea, structured.': 'உங்கள் யோசனை, ஒழுங்கமைக்கப்பட்ட வடிவில்.',
    'Project / Overview': 'திட்டம் / மேலோட்டம்',
    'Project workspace': 'திட்டப் பணியிடம்',
    'Input Studio': 'உள்ளீட்டு மையம்',
    'Requirements Review': 'தேவைகள் மதிப்பாய்வு',
    '8-Step Builder': '8 படி வடிவமைப்பு',
    'Builder journey': 'வடிவமைப்புப் பயணம்',
    'Continue': 'தொடரவும்',
    'Your workflow': 'உங்கள் பணிப்பாய்வு',
    'Project identity': 'திட்ட அடையாளம்',
    'Purpose & audience': 'நோக்கம் மற்றும் பயனர்கள்',
    'Scope & success': 'திட்ட வரம்பும் வெற்றியும்',
    'Project Name *': 'திட்டப் பெயர் *',
    'Project Description': 'திட்ட விளக்கம்',
    'Project Category / Industry': 'திட்ட வகை / தொழில்துறை',
    'Project Tagline': 'திட்டக் குறிக்கோள் வாசகம்',
    'Problem Statement': 'பிரச்சினை விளக்கம்',
    'Project Goals & Objectives': 'திட்ட இலக்குகளும் நோக்கங்களும்',
    'Target Audience': 'இலக்குப் பயனர்கள்',
    'User Personas': 'பயனர் சுயவிவரங்கள்',
    'User Roles & Responsibilities': 'பயனர் பாத்திரங்களும் பொறுப்புகளும்',
    'In Scope': 'திட்ட வரம்பிற்குள்',
    'Out of Scope': 'திட்ட வரம்பிற்கு வெளியே',
    'Business Constraints & Assumptions':
        'வணிகக் கட்டுப்பாடுகளும் அனுமானங்களும்',
    'Project Success Criteria': 'திட்ட வெற்றிக்கான அளவுகோல்கள்',
    'Back to overview': 'மேலோட்டத்திற்குத் திரும்புக',
    'Save Draft': 'வரைவைச் சேமி',
    'Save & Continue': 'சேமித்துத் தொடரவும்',
    'Saving…': 'சேமிக்கப்படுகிறது…',
    'Project / Input Studio': 'திட்டம் / உள்ளீட்டு மையம்',
    'Turn ideas into clear requirements':
        'யோசனைகளைத் தெளிவான தேவைகளாக மாற்றுங்கள்',
    'Text input': 'உரை உள்ளீடு',
    'Manual': 'கைமுறை உள்ளீடு',
    'Documents': 'ஆவணங்கள்',
    'Voice': 'குரல்',
    'Available': 'கிடைக்கிறது',
    'Not connected': 'இணைக்கப்படவில்லை',
    'Add a text source': 'உரை மூலத்தைச் சேர்க்கவும்',
    'Source title': 'மூலத் தலைப்பு',
    'Requirement source content': 'தேவைகளின் மூல உள்ளடக்கம்',
    'Upload PDF / DOCX / TXT': 'PDF / DOCX / TXT பதிவேற்றுக',
    'Save source': 'மூலத்தைச் சேமி',
    'Suggest using local rules': 'உள்ளூர் விதிகளின் மூலம் பரிந்துரை',
    'Review suggestions': 'பரிந்துரைகளை மதிப்பாய்வு செய்',
    'No saved sources yet.': 'சேமித்த மூலங்கள் இன்னும் இல்லை.',
    'You are in control': 'கட்டுப்பாடு உங்களிடம் உள்ளது',
    'Accept': 'ஏற்றுக்கொள்',
    'Edit & Accept': 'திருத்தி ஏற்றுக்கொள்',
    'Reject': 'நிராகரி',
    'Defer': 'ஒத்திவை',
    'Confirm': 'உறுதிப்படுத்து',
    'Requirement name': 'தேவையின் பெயர்',
    'Edit & confirm suggestion': 'பரிந்துரையைத் திருத்தி உறுதிப்படுத்து',
    'Open Input Studio': 'உள்ளீட்டு மையத்தைத் திறக்கவும்',
    'Continue to Builder': 'வடிவமைப்பிற்குத் தொடரவும்',
    'Email is required': 'மின்னஞ்சல் அவசியம்',
    'Enter a valid email address': 'சரியான மின்னஞ்சல் முகவரியை உள்ளிடவும்',
    'Password is required': 'கடவுச்சொல் அவசியம்',
    'Password must contain at least 12 characters':
        'கடவுச்சொல்லில் குறைந்தது 12 எழுத்துகள் இருக்க வேண்டும்',
    'Confirm your password': 'கடவுச்சொல்லை உறுதிப்படுத்தவும்',
    'Passwords do not match': 'கடவுச்சொற்கள் பொருந்தவில்லை',
  };

  return Localizations.maybeLocaleOf(context)?.languageCode == 'ta'
      ? tamilLabels[value] ?? advancedTamilLabels[value] ?? value
      : value;
}

String? localizedValidation(BuildContext context, String? error) {
  return error == null ? null : localizedLabel(context, error);
}

String localizedStageName(BuildContext context, int index, String english) {
  const tamil = [
    'அடையாளமும் பயனர்களும்',
    'அம்சங்களும் திரைகளும்',
    'வழிசெலுத்தல்',
    'தோற்றமும் பிராண்ட் வடிவமைப்பும்',
    'கூறுகளும் திரை அமைப்பும்',
    'ஊடாடலும் நிலைகளும்',
    'AI வடிவமைப்புப் பணியிடம்',
    'மதிப்பாய்வும் ஏற்றுமதியும்',
  ];

  return Localizations.maybeLocaleOf(context)?.languageCode == 'ta' &&
          index >= 0 &&
          index < tamil.length
      ? tamil[index]
      : english;
}

/// Translates static interface text without modifying API identifiers.
class LocalizedUiText extends StatelessWidget {
  const LocalizedUiText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Text(
      Localizations.maybeLocaleOf(context)?.languageCode == 'ta'
          ? localizedLabel(context, message)
          : message,
    );
  }
}
