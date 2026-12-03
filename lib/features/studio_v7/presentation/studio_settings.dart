import 'package:flutter/material.dart';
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
      Widget group(String title,String desc,Widget child)=>studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading(title,subtitle:desc),const SizedBox(height:15),child]));
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading('Settings',subtitle:'Manage project configuration, privacy, account security and subscriptions.'),
        const SizedBox(height:22),
        group('Project preferences','These settings describe the design target, not code generation.',Wrap(spacing:10,runSpacing:10,children:[
          studioTag('Project: ${d.name}'),studioTag('Target: ${d.target}'),studioTag('Category: ${d.category}'),studioTag('UI/UX only',icon:Icons.brush_outlined),
        ])),
        sectionSpace(),
        group('Editor preferences','Customize only your project design workspace. These preferences persist with the local draft.',Column(children:[
          SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.grid_on_outlined,color:violet),
            title:const Text('Snap to grid'),subtitle:const Text('Align element widths to a five-percent grid.'),
            value:d.snapToGrid,onChanged:(v)=>c.change(()=>d.snapToGrid=v)),
          const Divider(color:border),
          SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.grid_4x4_outlined,color:violet),
            title:const Text('Canvas alignment guides'),subtitle:const Text('Show a subtle dot grid behind preview frames.'),
            value:d.showCanvasGuides,onChanged:(v)=>c.change(()=>d.showCanvasGuides=v)),
          const Divider(color:border),
          SwitchListTile(contentPadding:EdgeInsets.zero,secondary:const Icon(Icons.aspect_ratio_outlined,color:violet),
            title:const Text('Compact editor canvas'),subtitle:const Text('Reduce vertical canvas height on small screens.'),
            value:d.compactEditor,onChanged:(v)=>c.change(()=>d.compactEditor=v)),
          const Divider(color:border),
          const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.keyboard_outlined,color:violet),
            title:Text('Editor shortcuts'),subtitle:Text('Ctrl+Z Undo  ·  Ctrl+Y Redo · Pan and zoom with pointer')),
        ])),
        sectionSpace(),
        group('Language & accessibility','Readable content and keyboard-friendly editing.',const Column(children:[
          ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.language_outlined,color:violet),
            title:Text('Language'),subtitle:Text('English workspace · full Tamil translation is planned, not enabled in this offline V8 preview.')),
          Divider(color:border),
          ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.accessibility_new_outlined,color:violet),
            title:Text('Design accessibility'),subtitle:Text('Check primary button contrast, missing routes and potential layout risks during Review.')),
        ])),
        sectionSpace(),
        group('Account & security','Your REQVIORA account is managed separately from app preview users.',Column(children:[
          ListTile(leading:const Icon(Icons.person_outline,color:violet),title:const Text('My profile'),subtitle:const Text('Profile details, email and security'),trailing:const Icon(Icons.chevron_right),onTap:()=>context.go('/account')),
          const Divider(color:border),
          ListTile(leading:const Icon(Icons.shield_outlined,color:violet),title:const Text('Two-factor authentication'),subtitle:const Text('Authenticator and session protection'),trailing:const Icon(Icons.chevron_right),onTap:isLocalDemo?null:()=>context.go('/security/mfa')),
        ])),
        sectionSpace(),
        group('Subscription & billing','Transparent plans, limits and invoices. Paid checkout has not been enabled.',Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[studioTag('Current plan: Workspace access'),const Spacer(),const Text('Monthly',style:TextStyle(fontSize:12)),Switch(value:annual,onChanged:(v)=>setState(()=>annual=v)),const Text('Yearly',style:TextStyle(fontSize:12))]),
          const SizedBox(height:12),
          LayoutBuilder(builder:(context,size){final itemWidth=size.maxWidth>=750?(size.maxWidth-20)/3:size.maxWidth;return Wrap(spacing:10,runSpacing:10,children:[
            for(final p in <(String,String,String,List<String>)>[
              ('Starter','Personal design','Price not announced',['Guided workflow','Theme presets','Draft export']),
              ('Pro','Power creators','Coming soon',['Extended projects','AI-assisted creation (subject to provider)','Advanced history']),
              ('Team','Organizations','Contact sales - planned',['Shared workspaces','Role based review','Team billing and controls']),
            ])
            SizedBox(width:itemWidth,child:studioCard(color:p.$1=='Starter'?const Color(0xFFF9F7FF):Colors.white,padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(p.$1,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w900)),const SizedBox(height:4),Text(p.$2,style:const TextStyle(fontSize:11,color:muted)),const SizedBox(height:8),Text(p.$3,style:const TextStyle(fontWeight:FontWeight.w800,color:violet,fontSize:13)),const Divider(height:20,color:border),for(final v in p.$4)Padding(padding:const EdgeInsets.only(bottom:7),child:Row(children:[const Icon(Icons.check,size:14,color:Color(0xFF079477)),const SizedBox(width:6),Expanded(child:Text(v,style:const TextStyle(fontSize:10)))])),const SizedBox(height:5),OutlinedButton(onPressed:null,child:Text(p.$1=='Starter'?'Current workspace':'Not available yet'))]))),
          ]);}),
          const SizedBox(height:12),const Text('No payment method is collected. Invoices, plan changes, renewals and cancellation become active only after server billing configuration and product approval.',style:TextStyle(fontSize:12,color:muted,height:1.5)),
        ])),
        sectionSpace(),
        group('Privacy & collaboration','Control access to private design materials.',Column(children:[
          const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.lock_outline,color:violet),title:Text('Private project by default'),subtitle:Text('No public sharing link created automatically.')),
          const Divider(color:border),
          const ListTile(contentPadding:EdgeInsets.zero,leading:Icon(Icons.group_outlined,color:violet),title:Text('Team invitations'),subtitle:Text('Invitations require verified backend permissions.'),trailing:Text('Backend controlled',style:TextStyle(fontSize:11,color:muted))),
          const Divider(color:border),
          ListTile(contentPadding:EdgeInsets.zero,leading:const Icon(Icons.cloud_off_outlined,color:violet),title:const Text('Backup & retention'),subtitle:Text(isLocalDemo ? 'Drafts are saved to this browser and persist across reloads. Export ZIP for backup.' : 'Versioned drafts are stored on the server.'),trailing:Text(isLocalDemo ? 'Browser-local' : 'Server policy',style:const TextStyle(fontSize:11,color:muted))),
        ])),
        sectionSpace(),
        group('Workspace actions','Review your progress or return to the project.',Row(children:[OutlinedButton.icon(onPressed:()=>context.go('/projects/${widget.projectId}/studio/8'),icon:const Icon(Icons.fact_check_outlined),label:const Text('Review & export')),const SizedBox(width:10),TextButton(onPressed:()=>context.go('/projects'),child:const Text('Back to projects'))])),
      ]);
    }));
  }
}
