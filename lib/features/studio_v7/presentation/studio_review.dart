import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../domain/studio_quality.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/auth/auth_session.dart';
import '../../workspace/application/workspace_providers.dart';
import '../../workspace/presentation/simulated_preview.dart';
import '../data/studio_blueprint_repository.dart';
import '../data/studio_export.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_review_overview.dart';
import 'studio_mapping_dialog.dart';

class StudioReviewPage extends ConsumerStatefulWidget {
  const StudioReviewPage({super.key,required this.projectId,required this.controller});
  final String projectId;
  final StudioController controller;
  @override
  ConsumerState<StudioReviewPage> createState()=>_StudioReviewPageState();
}
class _StudioReviewPageState extends ConsumerState<StudioReviewPage>{
  int section=0;
  bool exporting=false;
  bool projecting = false;
  bool mapping = false;
  String? message;
  static const labels=['Identity','Screens & features','Brand & components','Interactions','Validation','Export & share'];
  void next()=>setState(()=>section=(section+1).clamp(0,5).toInt());
  void back()=>setState(()=>section=(section-1).clamp(0,5).toInt());
  @override
  Widget build(BuildContext context){
    final c=widget.controller,d=c.draft;
    final problems=d.validate();
    final quality=StudioQuality.evaluate(d);
    Widget summary(String title,String value)=>Padding(padding:const EdgeInsets.only(bottom:12),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:150,child:Text(title,style:const TextStyle(color:muted,fontSize:12))),Expanded(child:Text(value,style:const TextStyle(color:ink,fontWeight:FontWeight.w700,fontSize:12)))]));
    final body=switch(section){
      0=>Column(children:[summary(uiText(context, 'Project', 'திட்டம்'),d.name),summary(uiText(context, 'Industry', 'தொழில் துறை'),d.category),summary(uiText(context, 'Audience', 'பயனர் குழு'),d.audience),summary(uiText(context, 'Idea', 'யோசனை'),d.idea),summary(uiText(context, 'Design target', 'வடிவமைப்புத் தளம்'),d.target),summary(uiText(context, 'Technology preference', 'தொழில்நுட்ப விருப்பம்'),d.webStack)]),
      1=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[summary(uiText(context, 'Screen count', 'திரைகளின் எண்ணிக்கை'),'${d.screens.length}'),for(final s in d.screens)Padding(padding:const EdgeInsets.only(bottom:13),child:studioCard(color:const Color(0xFFFDFDFF),padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.name,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800)),const SizedBox(height:6),Wrap(spacing:6,runSpacing:6,children:[for(final f in s.features)studioTag(f)])])))]),
      2=>Column(children:[summary(uiText(context, 'Theme', 'தோற்றம்'),d.palette),summary(uiText(context, 'Typography', 'எழுத்தமைப்பு'),d.font),summary(uiText(context, 'Density', 'அடர்த்தி'),d.density),summary(uiText(context, 'Component pack', 'கூறு தொகுப்பு'),d.componentPack),summary(uiText(context, 'Overrides', 'தனிப்பயன் மாற்றங்கள்'),'${d.overrides.length} custom styles'),const SizedBox(height:10),Center(child:PreviewPhone(draft:d,screen:d.screens.where((s)=>s.id==d.selectedScreenId).firstOrNull))]),
      3=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[summary(uiText(context, 'Actions', 'செயல்கள்'),'${d.rules.length}'),for(final r in d.rules)Padding(padding:const EdgeInsets.only(bottom:9),child:studioCard(padding:const EdgeInsets.all(12),child:Text('${r.source}: ${r.action} → ${r.action=='Navigate'?d.screens.where((s)=>s.id==r.target).map((s)=>s.name).firstOrNull??'Invalid target':r.message}',style:const TextStyle(fontSize:12))))]),
      4=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Icon(problems.isEmpty?Icons.check_circle:Icons.error_outline,color:problems.isEmpty?const Color(0xFF059669):Colors.orange,size:27),const SizedBox(width:9),Expanded(child:Text(problems.isEmpty?uiText(context, 'Local draft checks passed', 'உள்ளூர் வரைவு சரிபார்ப்புகள் வெற்றி பெற்றன'):'${problems.length} design issue(s) to review',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15)))]),
        const SizedBox(height:14),if(problems.isEmpty)const Text('All local screen, audience, feature and route checks passed. Official server approval is separate and requires a verified backend validation run.',style:TextStyle(color:muted,fontSize:12)),
        for(final p in problems)Padding(padding:const EdgeInsets.only(bottom:10),child:Row(children:[const Icon(Icons.warning_amber_rounded,color:Colors.orange,size:18),const SizedBox(width:8),Expanded(child:Text(p,style:const TextStyle(fontSize:12)))])),
        const SizedBox(height:14),studioCard(color:const Color(0xFFF8F9FD),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[const Icon(Icons.fact_check_outlined,color:violet),const SizedBox(width:9),Expanded(child:Text('Design quality · ${quality.score}/100',style:const TextStyle(color:ink,fontSize:15,fontWeight:FontWeight.w800)))]),
          const SizedBox(height:8),LinearProgressIndicator(value:quality.score/100,minHeight:7,borderRadius:BorderRadius.circular(8)),
          const SizedBox(height:8),Text('${quality.blocking} blocking checks · ${quality.advisories} improvement suggestions',style:const TextStyle(color:muted,fontSize:11)),
          const Divider(height:19,color:border),
          for(final f in quality.findings.take(12))Padding(padding:const EdgeInsets.symmetric(vertical:5),child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Icon(f.blocking?Icons.error_outline:Icons.lightbulb_outline,size:16,color:f.blocking?Colors.orange:violet),const SizedBox(width:8),
            Expanded(child:Text('${f.category}: ${f.message}',style:const TextStyle(fontSize:11,color:ink))),
          ])),
          if(quality.findings.isEmpty)const Text('No issues in the current local rule set.',style:TextStyle(fontSize:12,color:muted)),
        ])),
        const SizedBox(height:11),OutlinedButton.icon(onPressed:()async{final ok=await c.save(ref.read(apiClientProvider));if(mounted)setState(()=>message=ok ? (isLocalDemo ? 'Working draft saved on this device.' : 'Working draft saved to backend.') : 'Draft save failed. Download the ZIP for backup.');},icon:const Icon(Icons.save_outlined),label:Text(uiText(context, 'Save review draft', 'மதிப்பாய்வு வரைவைச் சேமி'))),
      ]),
      _=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        studioTag(uiText(context, 'Working draft · not approved', 'பணி வரைவு · அங்கீகரிக்கப்படவில்லை'),tint:const Color(0xFFB06F1E),icon:Icons.info_outline),const SizedBox(height:12),
        const Text('Export a complete project reference with screen specifications, feature mapping, navigation, theme, components and decisions.',style:TextStyle(color:muted,fontSize:12,height:1.5)),
        const SizedBox(height:15),
        studioCard(color:const Color(0xFFF8F9FE),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          heading(uiText(context, 'Second Brain working draft ZIP', 'Second Brain வரைவு ZIP'),subtitle:'19 structured reference files + manifest.json'),
          const SizedBox(height:14),Wrap(spacing:10,runSpacing:10,children:[
            FilledButton.icon(onPressed:problems.isEmpty&&!exporting?()=>exportDraft():null,icon:const Icon(Icons.download_rounded),label:Text(exporting?uiText(context, 'Preparing…', 'தயாராகிறது…'):uiText(context, 'Export draft ZIP', 'வரைவு ZIP ஏற்றுமதி'))),
            Tooltip(message: isLocalDemo ? 'Invitations are unavailable without a backend. Copy or export instead.' : 'Invite collaborators',child:OutlinedButton.icon(onPressed:isLocalDemo?null:()=>share(),icon:const Icon(Icons.share_outlined),label:Text(uiText(context, 'Share project', 'திட்டத்தைப் பகிர்')))),
            OutlinedButton.icon(onPressed:()=>copySummary(),icon:const Icon(Icons.copy_outlined),label:Text(uiText(context, 'Copy summary', 'சுருக்கத்தை நகலெடு'))),
          ]),
          const SizedBox(height:9),const Text('This download is an editable local draft export. Official approved exports require server validation, approval and permission checks.',style:TextStyle(color:muted,fontSize:11,height:1.5)),
        ])),const SizedBox(height:16),
        studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          heading(uiText(context, 'Local version history', 'உள்ளூர் பதிப்பு வரலாறு'),subtitle:'Create and restore editable snapshots in this browser.'),
          const SizedBox(height:12),OutlinedButton.icon(onPressed:d.approved?null:()=>c.snapshot(),icon:const Icon(Icons.add_circle_outline,size:17),label:Text(uiText(context, 'Save snapshot', 'நிலைப்பதிவைச் சேமி'))),
          const SizedBox(height:10),if(d.revisions.isEmpty)const Text('No snapshots yet.',style:TextStyle(color:muted,fontSize:12)),
          for(int i=d.revisions.length-1;i>=0;i--)Padding(padding:const EdgeInsets.only(bottom:7),child:Row(children:[
            const Icon(Icons.history,size:17,color:muted),const SizedBox(width:8),
            Expanded(child:Text('${d.revisions[i]['label']??'Draft snapshot'}',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600))),
            TextButton(onPressed:d.approved || c.saving ? null : () async {
              final revision = c.localRevision;
              final projectId = widget.projectId;
              final generation = authSession.generation;
              final snapshot = d.revisions[i];
              final ok = await confirmAction(context,'Restore local snapshot?',
                'Current changes will be replaced. You can use Undo to return to the current state.');
              if (!ok ||
                  !mounted ||
                  authSession.generation != generation ||
                  widget.projectId != projectId ||
                  !identical(widget.controller, c) ||
                  !identical(c.draft, d) ||
                  c.localRevision != revision ||
                  c.saving ||
                  d.approved ||
                  i >= d.revisions.length ||
                  !identical(d.revisions[i], snapshot)) {
                return;
              }
              setState(() => message = c.restoreSnapshot(i)
                ? 'Snapshot restored.'
                : 'Snapshot could not be restored.');
            },child:Text(uiText(context, 'Restore', 'மீட்டெடு'))),
          ])),
        ])),const SizedBox(height:14),
        studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading(uiText(context, 'Official approval & revision', 'அதிகாரப்பூர்வ அங்கீகாரமும் பதிப்பும்'),subtitle:'Server-authorized owner approval only.'),const SizedBox(height:12),
          const Row(children:[Icon(Icons.lock_outline,color:muted,size:18),SizedBox(width:9),Expanded(child:Text('Available only after a passing backend validation run on the exact revision. No fake approval is offered here.',style:TextStyle(fontSize:12,color:muted)))]),
          if (!isLocalDemo) ...[
            const SizedBox(height: 12),
            const Text('Official approval uses the project’s canonical Blueprint. Map the saved Studio features to server-confirmed requirements before validation. Structural mapping does not preserve every theme or asset detail. Review the canonical Blueprint before approval.'),
            if (d.approved) const Text('Server reports an approved revision. Studio editing is locked.'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(
                onPressed: c.saving || projecting ? null : previewProjection,
                child: Text(projecting ? 'Loading projection…' : 'Preview saved Studio Blueprint'),
              ),
              FilledButton(
                onPressed: !c.canUseServerAi || c.saving || mapping ? null : mapBlueprint,
                child: Text(mapping ? 'Mapping…' : 'Map confirmed requirements'),
              ),
              OutlinedButton(
                onPressed: c.saving || mapping ? null : () => openServerBuilder(7),
                child: Text(uiText(context, 'Open Blueprint workspace', 'வடிவமைப்புப் பணியிடத்தைத் திற')),
              ),
              OutlinedButton(
                onPressed: c.saving ? null : () => openServerBuilder(8),
                child: Text(uiText(context, 'Open server review and exports', 'பின்தள மதிப்பாய்வையும் ஏற்றுமதிகளையும் திற')),
              ),
            ]),
          ],
        ])),
      ]),
    };
    return Column(children:[
      if (d.approved) studioTag(uiText(context, 'Approved revision · read-only', 'அங்கீகரிக்கப்பட்ட பதிப்பு · வாசிக்க மட்டும்'), icon: Icons.lock_outline),
      StudioReviewOverview(draft:d),
      const SizedBox(height:14),
      studioCard(padding:const EdgeInsets.all(15),child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(int i=0;i<6;i++) Padding(padding:const EdgeInsets.only(right:9),child:ChoiceChip(label:Text('${i+1}. ${labels[i]}'),selected:section==i,onSelected:(_)=>setState(()=>section=i)))]))),
      const SizedBox(height:14),studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading('${section+1} / 6   ${labels[section]}',subtitle:uiText(context, 'Review this section before moving to the next.', 'அடுத்த பகுதிக்குச் செல்லும் முன் இதை மதிப்பாய்வு செய்யவும்.')),const Divider(height:28,color:border),body,
        if(message!=null)Padding(padding:const EdgeInsets.only(top:13),child:Text(message!,style:const TextStyle(color:muted,fontSize:12))),
        const SizedBox(height:23),Wrap(spacing:10,runSpacing:10,children:[OutlinedButton(onPressed:section==0?null:back,child:Text(uiText(context, 'Previous', 'முந்தையது'))),if(section<5)FilledButton.icon(onPressed:next,icon:const Icon(Icons.arrow_forward_rounded),label:Text(uiText(context, 'Next review', 'அடுத்த மதிப்பாய்வு')))else studioTag(uiText(context, 'Last review section', 'இறுதி மதிப்பாய்வுப் பகுதி'))]),
      ])),
    ]);
  }
  Future<void> openServerBuilder(int step) async {
    final controller = widget.controller;
    final projectId = widget.projectId;
    final generation = authSession.generation;
    final revision = controller.localRevision;
    if (controller.saving || mapping) return;
    if (!controller.serverSaved && !controller.draft.approved &&
        !await controller.save(ref.read(apiClientProvider))) {
      if (mounted && widget.projectId == projectId && identical(widget.controller, controller) && authSession.generation == generation && controller.localRevision == revision) setState(() => message = 'Save the Studio draft before opening the server workflow.');
      return;
    }
    if (mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, controller) &&
        authSession.generation == generation &&
        controller.localRevision == revision &&
        !controller.saving &&
        (controller.serverSaved || controller.draft.approved)) {
      context.go('/projects/$projectId/builder/$step');
    }
  }

  Future<void> mapBlueprint() async {
    final c = widget.controller;
    if (mapping || !c.canUseServerAi || c.draft.approved || c.saving) {
      return;
    }
    final originalDraft = c.draft;
    final projectId = widget.projectId;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, c) &&
        identical(c.draft, originalDraft) &&
        authSession.generation == generation &&
        !c.draft.approved;

    setState(() => mapping = true);
    try {
      final api = ref.read(apiClientProvider);
      if (c.draft.screens.isEmpty || c.draft.screens.any((screen) => screen.features.isEmpty)) {
        if (mounted) setState(() => message = 'Add at least one feature to every screen before mapping.');
        return;
      }
      final revision = c.localRevision;
      final requirements = await StudioBlueprintRepository(api).confirmedCandidates(widget.projectId);
      if (!mounted || !current() || !c.canUseServerAi || c.localRevision != revision || c.saving) return;
      final links = await showStudioMappingDialog(context, c.draft, requirements);
      if (!mounted || !current() || links == null || !c.canUseServerAi || c.localRevision != revision || c.saving) return;
      final ok = await c.mapCanonicalBlueprint(api, links, revision);
      if (mounted &&
          widget.projectId == projectId &&
          identical(widget.controller, c) &&
          authSession.generation == generation) {
        setState(() => message = ok
          ? 'Canonical Blueprint saved. Open server review to validate and approve.'
          : c.error ?? 'Draft changed. Review mappings again.');
      }
    } catch (_) {
      if (current()) setState(() => message = 'Confirmed requirements or mapping endpoint unavailable. Check backend configuration.');
    } finally {
      if (mounted) setState(() => mapping = false);
    }
  }

  Future<void> previewProjection() async {
    if (projecting || mapping) return;
    setState(() => projecting = true);
    final controller = widget.controller;
    final projectId = widget.projectId;
    final generation = authSession.generation;
    final api = ref.read(apiClientProvider);

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, controller) &&
        authSession.generation == generation;
    try {
      if (!controller.serverSaved && !controller.draft.approved &&
          !await controller.save(api)) {
        if (current()) setState(() => message = 'Save the Studio draft before requesting the projection.');
        return;
      }
      if (!mounted || !current() || controller.saving ||
          (!controller.serverSaved && !controller.draft.approved)) {
        return;
      }
      final originalDraft = controller.draft;
      final revision = controller.localRevision;
      final token = controller.token;
      final preview = await StudioBlueprintRepository(api).projectDraft(projectId);
      if (!mounted || !current() ||
          !identical(controller.draft, originalDraft) ||
          controller.localRevision != revision ||
          controller.token != token ||
          controller.saving) {
        return;
      }
      await showDialog<void>(context: context, builder: (dialogContext) => AlertDialog(
        title: Text('Blueprint projection · Draft ${preview.draftVersion}'),
        content: SizedBox(width: 780, child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Read-only preview. Official approval uses a separately saved and validated Blueprint.'),
            for (final issue in preview.issues) Padding(
              padding: const EdgeInsets.only(top: 6), child: Text(issue),
            ),
            const SizedBox(height: 12),
            SafePreview(blueprint: preview.blueprint),
          ],
        ))),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Close'))],
      ));
    } catch (error) {
      if (current()) setState(() => message = 'Studio Blueprint projection unavailable: $error');
    } finally {
      if (mounted) setState(() => projecting = false);
    }
  }

  Future<void> exportDraft()async{
    if (!mounted ||
        exporting ||
        widget.controller.saving ||
        widget.controller.draft.validate().isNotEmpty) {
      return;
    }
    setState(()=>exporting=true);
    try{
      final archive=buildStudioDraftZip(widget.controller.draft,widget.projectId);
      ref.read(downloadPortProvider).saveZip('REQVIORA_${widget.projectId}_SecondBrain_DRAFT.zip',archive.bytes);
      if(mounted)setState(()=>message='Downloaded ${archive.fileNames.length} working-draft files. Not an officially approved revision.');
    }catch(e){if(mounted)setState(()=>message='Export failed: $e');}
    finally{if(mounted)setState(()=>exporting=false);}
  }
  Future<void> copySummary() async {
    final controller = widget.controller;
    final d = controller.draft;
    final projectId = widget.projectId;
    final generation = authSession.generation;
    final revision = controller.localRevision;

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, controller) &&
        identical(controller.draft, d) &&
        controller.localRevision == revision &&
        authSession.generation == generation;

    final summary =
        '${d.name}\n${d.idea}\nPlatform: ${d.target}\nScreens: ${d.screens.map((s)=>s.name).join(', ')}';

    try {
      await Clipboard.setData(ClipboardData(text: summary));

      if (current()) {
        setState(() => message = uiText(
          context,
          'Project summary copied.',
          'திட்டச் சுருக்கம் நகலெடுக்கப்பட்டது.',
        ));
      }
    } catch (_) {
      if (current()) {
        setState(() => message = uiText(
          context,
          'Unable to copy the project summary.',
          'திட்டச் சுருக்கத்தை நகலெடுக்க முடியவில்லை.',
        ));
      }
    }
  }
  Future<void> share()async{
    final projectId = widget.projectId;
    final controller = widget.controller;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, controller) &&
        authSession.generation == generation;
    String email='';
    String role='Viewer';
    bool sending=false;
    bool completed=false;
    String? error;
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,rebuild)=>AlertDialog(
      title:Text(uiText(ctx,'Share project access','திட்ட அணுகலைப் பகிர்')),content:SizedBox(width:440,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Invite a verified collaborator. Actual access is granted only by the authenticated backend invitation flow.',style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:14),
        TextFormField(enabled:!sending && !completed,keyboardType:TextInputType.emailAddress,onChanged:(value)=>email=value,decoration:InputDecoration(labelText:uiText(ctx,'Email address','மின்னஞ்சல் முகவரி'))),
        const SizedBox(height:12),DropdownButtonFormField<String>(initialValue:role,decoration:const InputDecoration(labelText:'Project role'),items:const [DropdownMenuItem(value:'Viewer',child:Text('Viewer · read only')),DropdownMenuItem(value:'Editor',child:Text('Editor · edit draft'))],onChanged:sending || completed ? null : (v)=>rebuild(()=>role=v??role)),
        if(error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(error!,style:const TextStyle(color:Colors.red,fontSize:12))),
      ])),actions:[TextButton(onPressed:sending?null:()=>Navigator.pop(ctx),child:Text(uiText(ctx,'Cancel','ரத்து செய்'))),FilledButton(onPressed:sending || completed ? null : ()async{
        if(!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim())){rebuild(()=>error='Enter a valid email.');return;}
        if (!current() || sending || completed) return;
        rebuild(()=>sending=true);
        try{
          await ref.read(apiClientProvider).post('/api/projects/$projectId/invitations',{'recipientEmail':email.trim(),'role':role});
          if (ctx.mounted) {
            if (ModalRoute.of(ctx)?.isCurrent == true) {
              Navigator.pop(ctx);
            } else {
              rebuild(() {
                sending = false;
                completed = true;
                error = current()
                    ? 'Invitation record created.'
                    : 'The project session has changed. Close this dialog.';
              });
            }
          }
          if (current()) {
            setState(() => message =
                'Invitation record created by the backend. Email delivery depends on mail configuration.');
          }
        } catch (_) {
          if (ctx.mounted) {
            rebuild(() {
              sending = false;
              error = current()
                  ? 'Backend invitation unavailable or you lack project-owner access.'
                  : 'The project session has changed. Close this dialog.';
            });
          }
        }
      },child:Text(sending?uiText(ctx,'Sending…','அனுப்பப்படுகிறது…'):uiText(ctx,'Send invitation','அழைப்பை அனுப்பு')))],
    )));

  }
}
