import 'package:flutter/material.dart';

import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';

const _tamilSteps = [
  'அடையாளம் மற்றும் பயனர்கள்',
  'திரைகள் மற்றும் அம்சங்கள்',
  'தோற்றம்',
  'சின்னம் மற்றும் பிராண்ட்',
  'கூறுகள் மற்றும் வழிசெலுத்தல்',
  'இணைப்புகள் மற்றும் செயல்கள்',
  'வடிவமைப்புப் பணியிடம்',
  'மதிப்பாய்வு மற்றும் ஏற்றுமதி',
];

String studioStepLabel(BuildContext context, int step) =>
    uiText(context, studioSteps[step - 1], _tamilSteps[step - 1]);

String studioStepProgress(BuildContext context, int step) =>
    uiText(context, 'STEP $step OF 8', 'படி $step / 8');

String studioStepHeading(BuildContext context, int step) => uiText(
  context,
  'Step $step — ${studioSteps[step - 1]}',
  'படி $step — ${_tamilSteps[step - 1]}',
);

String studioJourneyProgress(BuildContext context, int step) {
  final percentage = ((step / 8) * 100).round();
  return uiText(context, '$percentage% journey', '$percentage% பயணம்');
}

/// Localize only fixed interface text; never translate saved project values.
String studioBuilderLabel(BuildContext context, String label) => uiText(
  context,
  label,
  _tamilLabels[label] ?? label,
);

const _tamilLabels = {
  'Back': 'பின்னால்',
  'Save draft': 'வரைவைச் சேமி',
  'Save & continue': 'சேமித்துத் தொடரவும்',
  'Saving...': 'சேமிக்கப்படுகிறது...',
  'Continue: features': 'தொடரவும்: அம்சங்கள்',
  'Continue: summary': 'தொடரவும்: சுருக்கம்',
  'Live preview': 'நேரடி முன்னோட்டம்',
  'Gemini suggestions': 'Gemini பரிந்துரைகள்',
  'Approved revision — read-only.': 'அங்கீகரிக்கப்பட்ட பதிப்பு — படிக்க மட்டும்.',
  '8-Step Guided Builder': '8 படி வழிகாட்டி',
  'From a simple idea to a complete UI/UX blueprint.':
      'எளிய யோசனையிலிருந்து முழுமையான UI/UX வரைபடம் வரை.',
  'Define audience, identity, scope and project requirements.':
      'பயனர்கள், அடையாளம், வரம்பு மற்றும் திட்டத் தேவைகளை வரையறுக்கவும்.',
  'Screens → features → summary.': 'திரைகள் → அம்சங்கள் → சுருக்கம்.',
  'Choose project-only colours, light or dark mode and typography.':
      'திட்டத்திற்கான நிறங்கள், ஒளி அல்லது இருள் முறை மற்றும் எழுத்துருவைத் தேர்ந்தெடுக்கவும்.',
  'Manage the project logo, illustrations and brand images.':
      'திட்டத்தின் சின்னம், விளக்கப்படங்கள் மற்றும் பிராண்ட் படங்களை நிர்வகிக்கவும்.',
  'Choose component styles and navigation placement.':
      'கூறுகளின் பாணியையும் வழிசெலுத்தல் இடத்தையும் தேர்ந்தெடுக்கவும்.',
  'Connect screens and configure component behaviors.':
      'திரைகளை இணைத்து கூறுகளின் செயல்களை அமைக்கவும்.',
  'Edit complete mockups, layers, properties and action routes.':
      'மாதிரிகள், அடுக்குகள், பண்புகள் மற்றும் செயல் வழிகளைத் திருத்தவும்.',
  'Review each section, validate and export project references.':
      'ஒவ்வொரு பகுதியையும் மதிப்பாய்வு செய்து சரிபார்த்து ஏற்றுமதி செய்யவும்.',
  'Add a target audience before continuing.':
      'தொடர்வதற்கு முன் இலக்குப் பயனர்களைச் சேர்க்கவும்.',
  'Choose at least one screen.': 'குறைந்தது ஒரு திரையைத் தேர்ந்தெடுக்கவும்.',
  'Add at least one feature to every screen.':
      'ஒவ்வொரு திரைக்கும் குறைந்தது ஒரு அம்சத்தைச் சேர்க்கவும்.',
  'One navigation action has no valid destination.':
      'ஒரு வழிசெலுத்தல் செயலுக்குச் செல்லுபடியான இலக்கு இல்லை.',
  'Save failed. Please retry.': 'சேமிக்க முடியவில்லை. மீண்டும் முயலவும்.',
  'Complete the previous steps before continuing.':
      'தொடர்வதற்கு முன் முந்தைய படிகளை முடிக்கவும்.',
  'Draft saved successfully': 'வரைவு வெற்றிகரமாகச் சேமிக்கப்பட்டது',
  'Save failed. Export a draft ZIP to keep a copy.':
      'சேமிக்க முடியவில்லை. நகலை வைத்திருக்க வரைவு ZIP ஐ ஏற்றுமதி செய்யவும்.',
};
