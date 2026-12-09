import 'package:flutter/material.dart';

import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';
import 'studio_panel_translations.dart';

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
  _tamilLabels[label] ?? studioPanelTamil[label] ?? label,
);

const _tamilLabels = {
  'Save the Studio draft before opening the server workflow.': 'பின்தளப் பணிப்பாய்வைத் திறக்கும் முன் Studio வரைவைச் சேமிக்கவும்.',
  'Add at least one feature to every screen before mapping.': 'இணைப்பதற்கு முன் ஒவ்வொரு திரைக்கும் குறைந்தது ஒரு அம்சத்தைச் சேர்க்கவும்.',
  'Canonical Blueprint saved. Open server review to validate and approve.': 'முதன்மை வடிவமைப்பு வரைவு சேமிக்கப்பட்டது. சரிபார்த்து அங்கீகரிக்க பின்தள மதிப்பாய்வைத் திறக்கவும்.',
  'Draft changed. Review mappings again.': 'வரைவு மாறியது. இணைப்புகளை மீண்டும் மதிப்பாய்வு செய்யவும்.',
  'Confirmed requirements or mapping endpoint unavailable. Check backend configuration.': 'உறுதிசெய்த தேவைகள் அல்லது இணைப்பு API கிடைக்கவில்லை. பின்தள அமைப்பைச் சரிபார்க்கவும்.',
  'Save the Studio draft before requesting the projection.': 'முன்னோட்டத்தைக் கோரும் முன் Studio வரைவைச் சேமிக்கவும்.',
  'Working draft saved on this device.': 'பணி வரைவு இந்தச் சாதனத்தில் சேமிக்கப்பட்டது.',
  'Working draft saved to backend.': 'பணி வரைவு பின்தளத்தில் சேமிக்கப்பட்டது.',
  'Draft save failed. Download the ZIP for backup.': 'வரைவைச் சேமிக்க முடியவில்லை. காப்புநகலுக்கு ZIP பதிவிறக்கவும்.',
  'Snapshot restored.': 'நிலைப்பதிவு மீட்டெடுக்கப்பட்டது.',
  'Snapshot could not be restored.': 'நிலைப்பதிவை மீட்டெடுக்க முடியவில்லை.',
  'Loading projection…': 'முன்னோட்டம் ஏற்றப்படுகிறது…',
  'Preview saved Studio Blueprint': 'சேமித்த Studio வடிவமைப்பு முன்னோட்டம்',
  'Mapping…': 'இணைக்கப்படுகிறது…',
  'Map confirmed requirements': 'உறுதிசெய்த தேவைகளை இணை',
  'Create and restore editable snapshots in this browser.': 'இந்த உலாவியில் திருத்தக்கூடிய நிலைப்பதிவுகளை உருவாக்கி மீட்டெடுக்கவும்.',
  'No snapshots yet.': 'நிலைப்பதிவுகள் இன்னும் இல்லை.',
  'Server-authorized owner approval only.': 'பின்தள அனுமதியுள்ள உரிமையாளரின் அங்கீகாரம் மட்டும்.',
  'Server reports an approved revision. Studio editing is locked.': 'பின்தளம் அங்கீகரிக்கப்பட்ட பதிப்பைக் காட்டுகிறது. Studio திருத்தம் பூட்டப்பட்டுள்ளது.',
  'Logo & Assets': 'சின்னம் மற்றும் படங்கள்',
  'Project-only PNG, JPG or WEBP images up to 500 KB.':
      'திட்டத்திற்கான PNG, JPG அல்லது WEBP படங்கள் (500 KB வரை).',
  'Layers': 'அடுக்குகள்',
  'Spark': 'ஒளிப்பொறி',
  'Globe': 'உலகம்',
  'Network': 'வலையமைப்பு',
  'Heart': 'இதயம்',
  'Book': 'புத்தகம்',
  'Check': 'சரிக்குறி',
  'Bolt': 'மின்னல்',
  'Upload / replace': 'பதிவேற்று / மாற்று',
  'Remove': 'நீக்கு',
  'Illustration / icon style': 'விளக்கப்படம் / குறியீட்டுப் பாணி',
  'Add image': 'படத்தைச் சேர்',
  'Image': 'படம்',
  'Replace image': 'படத்தை மாற்று',
  'Remove image': 'படத்தை நீக்கு',
  'Name asset': 'படத்திற்குப் பெயரிடு',
  'No images uploaded yet. Uploads are saved per project.':
      'படங்கள் இன்னும் பதிவேற்றப்படவில்லை. படங்கள் ஒவ்வொரு திட்டத்திற்கும் தனியாகச் சேமிக்கப்படும்.',
  'Image could not be loaded.': 'படத்தை ஏற்ற முடியவில்லை.',
  'Image could not be loaded. Choose a supported image up to 500 KB.':
      'படத்தை ஏற்ற முடியவில்லை. 500 KB வரையிலான ஆதரிக்கப்படும் படத்தைத் தேர்ந்தெடுக்கவும்.',
  'My Projects': 'எனது திட்டங்கள்',
  'Templates': 'வார்ப்புருக்கள்',
  'Input Studio': 'உள்ளீட்டுப் பணியிடம்',
  'Builder / Project Studio': 'வடிவமைப்பு / திட்ட மையம்',
  '8 guided steps': '8 வழிகாட்டப்பட்ட படிகள்',
  'Settings': 'அமைப்புகள்',
  'Project settings': 'திட்ட அமைப்புகள்',
  'Create Project': 'திட்டத்தை உருவாக்கு',
  'Turn your idea into a complete UI/UX blueprint':
      'உங்கள் யோசனையை முழுமையான UI/UX வரைபடமாக மாற்றுங்கள்',
  'Search projects, templates, or docs...':
      'திட்டங்கள், வார்ப்புருக்கள் அல்லது ஆவணங்களைத் தேடுங்கள்...',
  'Notifications': 'அறிவிப்புகள்',
  'No new notifications on this device.': 'இந்தச் சாதனத்தில் புதிய அறிவிப்புகள் இல்லை.',
  'Close': 'மூடு',
  'Help & Docs': 'உதவி மற்றும் ஆவணங்கள்',
  'Saved on this device': 'இந்தச் சாதனத்தில் சேமிக்கப்பட்டது',
  'Saved on server': 'சேவையகத்தில் சேமிக்கப்பட்டது',
  'Unsaved changes': 'சேமிக்கப்படாத மாற்றங்கள்',
  'Logout': 'வெளியேறு',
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
