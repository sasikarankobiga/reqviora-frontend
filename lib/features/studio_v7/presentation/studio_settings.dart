import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../../../core/config/app_config.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_shell.dart';

class StudioSettingsPage extends ConsumerStatefulWidget {
  const StudioSettingsPage({super.key,required this.projectId});
  final String projectId;
  @override
  ConsumerState<StudioSettingsPage> createState()=>_StudioSettingsPageState();
}
class _StudioSettingsPageState extends ConsumerState<StudioSettingsPage> {
  bool annual=false;
  @override
  void initState() {
    super.initState();
    Future.microtask(() => studioFor(widget.projectId).load(ref.read(apiClientProvider)));
  }
  @override
  Widget build(BuildContext context){
    final c=studioFor(widget.projectId);
    return StudioShell(projectId:widget.projectId,title:'Project settings',step:9,child:AnimatedBuilder(animation:c,builder:(context,_){
      final d=c.draft;
      String tr(String value) => uiText(context, value, _settingsTamil[value] ?? value);
      Widget group(String title,String desc,Widget child)=>studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading(tr(title),subtitle:tr(desc)),const SizedBox(height:15),child]));
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading(tr('Settings'),subtitle:tr('Manage project configuration, privacy, account security and subscriptions.')),
        const SizedBox(height:22),
        group('Project preferences','These settings describe the design target, not code generation.',Wrap(spacing:10,runSpacing:10,children:[
          studioTag(uiText(context, 'Project: ${d.name}', 'திட்டம்: ${d.name}')),studioTag(uiText(context, 'Target: ${d.target}', 'இலக்கு: ${d.target}')),studioTag(uiText(context, 'Category: ${d.category}', 'வகை: ${d.category}')),studioTag(tr('UI/UX only'),icon:Icons.brush_outlined),
        ])),
        sectionSpace(),
        group('Editor preferences','Customize only your project design workspace. These preferences persist with the local draft.',Column(children:[
          SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.grid_on_outlined,color:violet),
            title:Text(tr('Snap to grid')),subtitle:Text(tr('Align element widths to a five-percent grid.')),
            value:d.snapToGrid,onChanged:(v)=>c.change(()=>d.snapToGrid=v)),
          const Divider(color:border),
          SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.grid_4x4_outlined,color:violet),
            title:Text(tr('Canvas alignment guides')),subtitle:Text(tr('Show a subtle dot grid behind preview frames.')),
            value:d.showCanvasGuides,onChanged:(v)=>c.change(()=>d.showCanvasGuides=v)),
          const Divider(color:border),
          SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.aspect_ratio_outlined,color:violet),
            title:Text(tr('Compact editor canvas')),subtitle:Text(tr('Reduce vertical canvas height on small screens.')),
            value:d.compactEditor,onChanged:(v)=>c.change(()=>d.compactEditor=v)),
          const Divider(color:border),
          ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.keyboard_outlined,color:violet),
            title:Text(tr('Editor shortcuts')),subtitle:Text(tr('Ctrl+Z Undo  ·  Ctrl+Y Redo · Pan and zoom with pointer'))),
        ])),
        sectionSpace(),
        group('Language & accessibility','Readable content and keyboard-friendly editing.',Column(children:[
          ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.language_outlined,color:violet),
            title:Text(tr('Language')),subtitle:Text(tr('Choose English or Tamil using the workspace language selector.'))),
          const Divider(color:border),
          ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.accessibility_new_outlined,color:violet),
            title:Text(tr('Design accessibility')),subtitle:Text(tr('Check primary button contrast, missing routes and potential layout risks during Review.'))),
        ])),
        sectionSpace(),
        group('Account & security','Your REQVIORA account is managed separately from app preview users.',Column(children:[
          ListTile(leading:const Icon(Icons.person_outline,color:violet),title:Text(tr('My profile')),subtitle:Text(tr('Profile details, email and security')),trailing:const Icon(Icons.chevron_right),onTap:()=>context.go('/account')),
          const Divider(color:border),
          ListTile(leading:const Icon(Icons.shield_outlined,color:violet),title:Text(tr('Two-factor authentication')),subtitle:Text(tr('Authenticator and session protection')),trailing:const Icon(Icons.chevron_right),onTap:isLocalDemo?null:()=>context.go('/security/mfa')),
        ])),
        sectionSpace(),
        group('Subscription & billing','Transparent plans, limits and invoices. Paid checkout has not been enabled.',Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[studioTag(tr('Current plan: Workspace access')),const Spacer(),Text(tr('Monthly'),style:const TextStyle(fontSize:12)),Switch(value:annual,onChanged:(v)=>setState(()=>annual=v)),Text(tr('Yearly'),style:const TextStyle(fontSize:12))]),
          const SizedBox(height:12),
          LayoutBuilder(builder:(context,size){final itemWidth=size.maxWidth>=750?(size.maxWidth-20)/3:size.maxWidth;return Wrap(spacing:10,runSpacing:10,children:[
            for(final p in <(String,String,String,List<String>)>[
              ('Starter','Personal design','Price not announced',['Guided workflow','Theme presets','Draft export']),
              ('Pro','Power creators','Coming soon',['Extended projects','AI-assisted creation (subject to provider)','Advanced history']),
              ('Team','Organizations','Contact sales - planned',['Shared workspaces','Role based review','Team billing and controls']),
            ])
            SizedBox(width:itemWidth,child:studioCard(color:p.$1=='Starter'?const Color(0xFFF9F7FF):Colors.white,padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(tr(p.$1),style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900)),const SizedBox(height:4),Text(tr(p.$2),style:const TextStyle(fontSize:11,color:muted)),const SizedBox(height:8),Text(tr(p.$3),style:const TextStyle(fontWeight:FontWeight.w800,color:violet,fontSize:13)),const Divider(height:20,color:border),for(final v in p.$4)Padding(padding:const EdgeInsets.only(bottom:7),child:Row(children:[const Icon(Icons.check,size:14,color:Color(0xFF079477)),const SizedBox(width:6),Expanded(child:Text(tr(v),style:const TextStyle(fontSize:10)))])),const SizedBox(height:5),OutlinedButton(onPressed:null,child:Text(tr(p.$1=='Starter'?'Current workspace':'Not available yet')))]))),
          ]);}),
          const SizedBox(height:12),Text(tr('No payment method is collected. Invoices, plan changes, renewals and cancellation become active only after server billing configuration and product approval.'),style:const TextStyle(fontSize:12,color:muted,height:1.5)),
        ])),
        sectionSpace(),
        group('Privacy & collaboration','Control access to private design materials.',Column(children:[
          ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.lock_outline,color:violet),title:Text(tr('Private project by default')),subtitle:Text(tr('No public sharing link created automatically.'))),
          const Divider(color:border),
          ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.group_outlined,color:violet),title:Text(tr('Team invitations')),subtitle:Text(tr('Invitations require verified backend permissions.')),trailing:Text(tr('Backend controlled'),style:const TextStyle(fontSize:11,color:muted))),
          const Divider(color:border),
          ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.cloud_off_outlined,color:violet),title:Text(tr('Backup & retention')),subtitle:Text(tr(isLocalDemo ? 'Drafts are saved to this browser and persist across reloads. Export ZIP for backup.' : 'Versioned drafts are stored on the server.')),trailing:Text(tr(isLocalDemo ? 'Browser-local' : 'Server policy'),style:const TextStyle(fontSize:11,color:muted))),
        ])),
        sectionSpace(),
        group('Workspace actions','Review your progress or return to the project.',Row(children:[OutlinedButton.icon(onPressed:()=>context.go('/projects/${widget.projectId}/studio/8'),icon:const Icon(Icons.fact_check_outlined),label:Text(tr('Review & export'))),const SizedBox(width:10),TextButton(onPressed:()=>context.go('/projects'),child:Text(tr('Back to projects')))])),
      ]);
    }));
  }
}

const _settingsTamil = <String, String>{
  'Settings': 'அமைப்புகள்',
  'Manage project configuration, privacy, account security and subscriptions.': 'திட்ட அமைப்பு, தனியுரிமை, கணக்குப் பாதுகாப்பு மற்றும் சந்தாக்களை நிர்வகிக்கவும்.',
  'Project preferences': 'திட்ட விருப்பங்கள்',
  'These settings describe the design target, not code generation.': 'இவை வடிவமைப்பு இலக்கைக் குறிக்கின்றன; குறியீட்டு உருவாக்கத்தை அல்ல.',
  'UI/UX only': 'UI/UX மட்டும்',
  'Editor preferences': 'திருத்தி விருப்பங்கள்',
  'Customize only your project design workspace. These preferences persist with the local draft.': 'திட்ட வடிவமைப்புப் பணியிடத்தைத் தனிப்பயனாக்கவும். இந்த விருப்பங்கள் உள்ளூர் வரைவுடன் சேமிக்கப்படும்.',
  'Snap to grid': 'கட்டத்துடன் பொருத்து',
  'Align element widths to a five-percent grid.': 'கூறுகளின் அகலத்தை ஐந்து சதவீதக் கட்டத்தில் பொருத்தவும்.',
  'Canvas alignment guides': 'வடிவமைப்புத் தளச் சீரமைப்பு வழிகாட்டிகள்',
  'Show a subtle dot grid behind preview frames.': 'முன்னோட்டச் சட்டங்களின் பின்னால் புள்ளிக் கட்டத்தைக் காட்டு.',
  'Compact editor canvas': 'சிறிய திருத்தித் தளம்',
  'Reduce vertical canvas height on small screens.': 'சிறிய திரைகளில் வடிவமைப்புத் தளத்தின் உயரத்தைக் குறைக்கவும்.',
  'Editor shortcuts': 'திருத்திக் குறுக்குவழிகள்',
  'Ctrl+Z Undo  ·  Ctrl+Y Redo · Pan and zoom with pointer': 'Ctrl+Z செயல்நீக்கு · Ctrl+Y மீண்டும் செய் · சுட்டியால் நகர்த்து மற்றும் பெரிதாக்கு',
  'Language & accessibility': 'மொழி மற்றும் அணுகல்தன்மை',
  'Readable content and keyboard-friendly editing.': 'படிக்கக்கூடிய உள்ளடக்கம் மற்றும் விசைப்பலகை வழித் திருத்தம்.',
  'Language': 'மொழி',
  'Choose English or Tamil using the workspace language selector.': 'பணியிட மொழித் தேர்வி மூலம் ஆங்கிலம் அல்லது தமிழைத் தேர்ந்தெடுக்கவும்.',
  'Design accessibility': 'வடிவமைப்பு அணுகல்தன்மை',
  'Check primary button contrast, missing routes and potential layout risks during Review.': 'மதிப்பாய்வில் முதன்மைப் பொத்தானின் நிற வேறுபாடு, விடுபட்ட வழிகள் மற்றும் அமைப்புச் சிக்கல்களைச் சரிபார்க்கவும்.',
  'Account & security': 'கணக்கு மற்றும் பாதுகாப்பு',
  'Your REQVIORA account is managed separately from app preview users.': 'REQVIORA கணக்கு, செயலி முன்னோட்டப் பயனர்களிலிருந்து தனியாக நிர்வகிக்கப்படுகிறது.',
  'My profile': 'எனது சுயவிவரம்',
  'Profile details, email and security': 'சுயவிவர விவரங்கள், மின்னஞ்சல் மற்றும் பாதுகாப்பு',
  'Two-factor authentication': 'இரு-காரணி அங்கீகாரம்',
  'Authenticator and session protection': 'அங்கீகாரச் செயலி மற்றும் அமர்வுப் பாதுகாப்பு',
  'Subscription & billing': 'சந்தா மற்றும் கட்டணம்',
  'Transparent plans, limits and invoices. Paid checkout has not been enabled.': 'தெளிவான திட்டங்கள், வரம்புகள் மற்றும் விலைப்பட்டியல்கள். உண்மையான கட்டணம் இயக்கப்படவில்லை.',
  'Current plan: Workspace access': 'தற்போதைய திட்டம்: பணியிட அணுகல்',
  'Monthly': 'மாதாந்திரம்',
  'Yearly': 'வருடாந்திரம்',
  'Starter': 'தொடக்கநிலை',
  'Personal design': 'தனிப்பட்ட வடிவமைப்பு',
  'Price not announced': 'விலை அறிவிக்கப்படவில்லை',
  'Guided workflow': 'வழிகாட்டப்பட்ட பணிப்பாய்வு',
  'Theme presets': 'முன்னமைக்கப்பட்ட தோற்றங்கள்',
  'Draft export': 'வரைவு ஏற்றுமதி',
  'Pro': 'Pro',
  'Power creators': 'மேம்பட்ட படைப்பாளர்கள்',
  'Coming soon': 'விரைவில்',
  'Extended projects': 'கூடுதல் திட்டங்கள்',
  'AI-assisted creation (subject to provider)': 'AI உதவியுடன் உருவாக்கம் (வழங்குநரைப் பொறுத்தது)',
  'Advanced history': 'மேம்பட்ட பதிப்பு வரலாறு',
  'Team': 'குழு',
  'Organizations': 'நிறுவனங்கள்',
  'Contact sales - planned': 'விற்பனைத் தொடர்பு - திட்டமிடப்பட்டது',
  'Shared workspaces': 'பகிரப்பட்ட பணியிடங்கள்',
  'Role based review': 'பங்கு அடிப்படையிலான மதிப்பாய்வு',
  'Team billing and controls': 'குழுக் கட்டணம் மற்றும் கட்டுப்பாடுகள்',
  'Current workspace': 'தற்போதைய பணியிடம்',
  'Not available yet': 'இன்னும் கிடைக்கவில்லை',
  'No payment method is collected. Invoices, plan changes, renewals and cancellation become active only after server billing configuration and product approval.': 'கட்டண முறை சேகரிக்கப்படுவதில்லை. பின்தளக் கட்டண அமைப்பு மற்றும் தயாரிப்பு அங்கீகாரத்திற்குப் பிறகே விலைப்பட்டியல், திட்ட மாற்றம், புதுப்பித்தல் மற்றும் ரத்து செய்தல் செயல்படும்.',
  'Privacy & collaboration': 'தனியுரிமை மற்றும் கூட்டுப்பணி',
  'Control access to private design materials.': 'தனிப்பட்ட வடிவமைப்பு உள்ளடக்கத்திற்கான அணுகலைக் கட்டுப்படுத்தவும்.',
  'Private project by default': 'இயல்பாகத் தனிப்பட்ட திட்டம்',
  'No public sharing link created automatically.': 'பொதுப் பகிர்வு இணைப்பு தானாக உருவாக்கப்படாது.',
  'Team invitations': 'குழு அழைப்புகள்',
  'Invitations require verified backend permissions.': 'அழைப்புகளுக்கு உறுதிசெய்யப்பட்ட பின்தள அனுமதிகள் தேவை.',
  'Backend controlled': 'பின்தளக் கட்டுப்பாடு',
  'Backup & retention': 'காப்புநகல் மற்றும் தரவுத் தக்கவைப்பு',
  'Drafts are saved to this browser and persist across reloads. Export ZIP for backup.': 'வரைவுகள் இந்த உலாவியில் சேமிக்கப்படும்; மீளேற்றத்திற்குப் பின்னும் இருக்கும். காப்புநகலுக்கு ZIP ஏற்றுமதி செய்யவும்.',
  'Versioned drafts are stored on the server.': 'பதிப்புகளுடன் கூடிய வரைவுகள் சேவையகத்தில் சேமிக்கப்படும்.',
  'Browser-local': 'உலாவியில் மட்டும்',
  'Server policy': 'சேவையகக் கொள்கை',
  'Workspace actions': 'பணியிடச் செயல்கள்',
  'Review your progress or return to the project.': 'முன்னேற்றத்தை மதிப்பாய்வு செய்யவும் அல்லது திட்டத்திற்குத் திரும்பவும்.',
  'Review & export': 'மதிப்பாய்வு மற்றும் ஏற்றுமதி',
  'Back to projects': 'திட்டங்களுக்குத் திரும்பு',
};
