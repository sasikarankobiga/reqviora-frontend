import 'package:flutter/material.dart';
import '../domain/studio_quality.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../../../core/config/app_config.dart';
import '../../workspace/application/workspace_providers.dart';
import '../../workspace/presentation/simulated_preview.dart';
import '../data/studio_blueprint_repository.dart';
import '../data/studio_ai_repository.dart';
import '../data/studio_export.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_review_overview.dart';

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
      0=>Column(children:[summary('Project',d.name),summary('Industry',d.category),summary('Audience',d.audience),summary('Idea',d.idea),summary('Design target',d.target),summary('Technology preference',d.webStack)]),
      1=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[summary('Screen count','${d.screens.length}'),for(final s in d.screens)Padding(padding:const EdgeInsets.only(bottom:13),child:studioCard(color:const Color(0xFFFDFDFF),padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(s.name,style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800)),const SizedBox(height:6),Wrap(spacing:6,runSpacing:6,children:[for(final f in s.features)studioTag(f)])])))]),
      2=>Column(children:[summary('Theme',d.palette),summary('Typography',d.font),summary('Density',d.density),summary('Component pack',d.componentPack),summary('Overrides','${d.overrides.length} custom styles'),const SizedBox(height:10),Center(child:PreviewPhone(draft:d,screen:d.screens.where((s)=>s.id==d.selectedScreenId).firstOrNull))]),
      3=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[summary('Actions','${d.rules.length}'),for(final r in d.rules)Padding(padding:const EdgeInsets.only(bottom:9),child:studioCard(padding:const EdgeInsets.all(12),child:Text('${r.source}: ${r.action} → ${r.action=='Navigate'?d.screens.where((s)=>s.id==r.target).map((s)=>s.name).firstOrNull??'Invalid target':r.message}',style:const TextStyle(fontSize:12))))]),
      4=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[Icon(problems.isEmpty?Icons.check_circle:Icons.error_outline,color:problems.isEmpty?const Color(0xFF059669):Colors.orange,size:27),const SizedBox(width:9),Expanded(child:Text(problems.isEmpty?'Local draft checks passed':'${problems.length} design issue(s) to review',style:const TextStyle(fontWeight:FontWeight.w800,fontSize:15)))]),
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
        const SizedBox(height:11),OutlinedButton.icon(onPressed:()async{final ok=await c.save(ref.read(apiClientProvider));if(mounted)setState(()=>message=ok ? (isLocalDemo ? 'Working draft saved on this device.' : 'Working draft saved to backend.') : 'Draft save failed. Download the ZIP for backup.');},icon:const Icon(Icons.save_outlined),label:const Text('Save review draft')),
      ]),
      _=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        studioTag('Working draft · not approved',tint:const Color(0xFFB06F1E),icon:Icons.info_outline),const SizedBox(height:12),
        const Text('Export a complete project reference with screen specifications, feature mapping, navigation, theme, components and decisions.',style:TextStyle(color:muted,fontSize:12,height:1.5)),
        const SizedBox(height:15),
        studioCard(color:const Color(0xFFF8F9FE),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          heading('Second Brain working draft ZIP',subtitle:'19 structured reference files + manifest.json'),
          const SizedBox(height:14),Wrap(spacing:10,runSpacing:10,children:[
            FilledButton.icon(onPressed:problems.isEmpty&&!exporting?()=>exportDraft():null,icon:const Icon(Icons.download_rounded),label:Text(exporting?'Preparing…':'Export draft ZIP')),
            Tooltip(message: isLocalDemo ? 'Invitations are unavailable without a backend. Copy or export instead.' : 'Invite collaborators',child:OutlinedButton.icon(onPressed:isLocalDemo?null:()=>share(),icon:const Icon(Icons.share_outlined),label:const Text('Share project'))),
            OutlinedButton.icon(onPressed:()=>copySummary(),icon:const Icon(Icons.copy_outlined),label:const Text('Copy summary')),
          ]),
          const SizedBox(height:9),const Text('This download is an editable local draft export. Official approved exports require server validation, approval and permission checks.',style:TextStyle(color:muted,fontSize:11,height:1.5)),
        ])),const SizedBox(height:16),
        studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          heading('Local version history',subtitle:'Create and restore editable snapshots in this browser.'),
          const SizedBox(height:12),OutlinedButton.icon(onPressed:()=>c.snapshot(),icon:const Icon(Icons.add_circle_outline,size:17),label:const Text('Save snapshot')),
          const SizedBox(height:10),if(d.revisions.isEmpty)const Text('No snapshots yet.',style:TextStyle(color:muted,fontSize:12)),
          for(int i=d.revisions.length-1;i>=0;i--)Padding(padding:const EdgeInsets.only(bottom:7),child:Row(children:[
            const Icon(Icons.history,size:17,color:muted),const SizedBox(width:8),
            Expanded(child:Text('${d.revisions[i]['label']??'Draft snapshot'}',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w600))),
            TextButton(onPressed:()async{
              final ok=await confirmAction(context,'Restore local snapshot?',
                'Current changes will be replaced. You can use Undo to return to the current state.');
              if(ok && mounted)setState(()=>message=c.restoreSnapshot(i)?'Snapshot restored.':'Snapshot could not be restored.');
            },child:const Text('Restore')),
          ])),
        ])),const SizedBox(height:14),
        studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading('Official approval & revision',subtitle:'Server-authorized owner approval only.'),const SizedBox(height:12),
          const Row(children:[Icon(Icons.lock_outline,color:muted,size:18),SizedBox(width:9),Expanded(child:Text('Available only after a passing backend validation run on the exact revision. No fake approval is offered here.',style:TextStyle(fontSize:12,color:muted)))]),
          if (!isLocalDemo) ...[
            const SizedBox(height: 12),
            const Text('Official approval uses the project’s canonical Blueprint. Studio changes require review in the Blueprint workflow.'),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              OutlinedButton(
                onPressed: c.saving || projecting ? null : previewProjection,
                child: Text(projecting ? 'Loading projection…' : 'Preview saved Studio Blueprint'),
              ),
              OutlinedButton(
                onPressed: c.saving || mapping || c.draft.approved ? null : mapBlueprint,
                child: Text(mapping ? 'Mapping…' : 'Map Studio to Blueprint'),
              ),
              OutlinedButton(
                onPressed: c.saving ? null : () => openServerBuilder(7),
                child: const Text('Open Blueprint workspace'),
              ),
              OutlinedButton(
                onPressed: c.saving ? null : () => openServerBuilder(8),
                child: const Text('Open server review and exports'),
              ),
            ]),
          ],
        ])),
      ]),
    };
    return Column(children:[
      StudioReviewOverview(draft:d),
      const SizedBox(height:14),
      studioCard(padding:const EdgeInsets.all(15),child:SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[for(int i=0;i<6;i++) Padding(padding:const EdgeInsets.only(right:9),child:ChoiceChip(label:Text('${i+1}. ${labels[i]}'),selected:section==i,onSelected:(_)=>setState(()=>section=i)))]))),
      const SizedBox(height:14),studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading('${section+1} / 6   ${labels[section]}',subtitle:'Review this section before moving to the next.'),const Divider(height:28,color:border),body,
        if(message!=null)Padding(padding:const EdgeInsets.only(top:13),child:Text(message!,style:const TextStyle(color:muted,fontSize:12))),
        const SizedBox(height:23),Row(children:[OutlinedButton(onPressed:section==0?null:back,child:const Text('Previous')),const Spacer(),if(section<5)FilledButton.icon(onPressed:next,icon:const Icon(Icons.arrow_forward_rounded),label:const Text('Next review'))else studioTag('Last review section')]),
      ])),
    ]);
  }
  Future<void> mapBlueprint() async {
    if (mapping) return;
    setState(() => mapping = true);
    final controller = widget.controller;
    final api = ref.read(apiClientProvider);
    final projectId = widget.projectId;
    final requirementRepository = StudioAiRepository(api, projectId);
    try {
      if (!controller.serverSaved && !await controller.save(api)) {
        if (mounted) setState(() => message = controller.error ?? 'Save the Studio draft before mapping.');
        return;
      }
      final token = controller.token;
      final revision = controller.localRevision;
      final screens = controller.draft.screens;
      final features = [
        for (final screen in screens)
          for (final feature in screen.features)
            (id: screen.id, screen: screen.name, name: feature),
      ];
      if (token == null || screens.isEmpty || screens.any((screen) => screen.features.isEmpty)) {
        if (mounted) setState(() => message = 'Save the draft and add at least one feature to every screen.');
        return;
      }
      final requirements = await requirementRepository.confirmedCandidates();
      if (!mounted) return;
      if (requirements.isEmpty) {
        setState(() => message = 'Confirm requirements in Source Review before mapping.');
        return;
      }
      final selections = <int, String>{};
      final links = await showDialog<List<StudioRequirementLink>>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            title: const Text('Link Studio features to requirements'),
            content: SizedBox(
              width: 560,
              height: MediaQuery.sizeOf(context).height * 0.5,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Choose one confirmed requirement per feature, up to 50 distinct requirements. This replaces the current Blueprint draft. Review the result before approval.'),
                  const SizedBox(height: 12),
                  Expanded(
                    child: ListView.builder(
                      itemCount: features.length,
                      itemBuilder: (context, index) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: DropdownButtonFormField<String>(
                          key: ValueKey(index),
                          isExpanded: true,
                          initialValue: selections[index],
                          decoration: InputDecoration(
                            labelText: '${features[index].screen} · ${features[index].name}',
                          ),
                          items: [
                            for (final item in requirements)
                              DropdownMenuItem(value: item.id, child: Text(
                                '${item.title} (${item.id})', overflow: TextOverflow.ellipsis,
                              )),
                          ],
                          onChanged: (value) {
                            if (value != null) update(() => selections[index] = value);
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              FilledButton(
                onPressed: selections.length != features.length || selections.values.toSet().length > 50
                    ? null
                    : () => Navigator.pop(dialogContext, <StudioRequirementLink>[
                        for (var i = 0; i < features.length; i++)
                          (screenId: features[i].id, feature: features[i].name, requirementId: selections[i]!),
                      ]),
                child: const Text('Save Blueprint draft'),
              ),
            ],
          ),
        ),
      );
      if (!mounted || links == null) return;
      if (!controller.serverSaved || controller.localRevision != revision || controller.token != token) {
        setState(() => message = 'The Studio draft changed. Save it and map again.');
        return;
      }
      requirementRepository.ensureSession();
      await StudioBlueprintRepository(api).mapToBlueprint(projectId, token, links);
      if (mounted) context.go('/projects/$projectId/builder/7');
    } catch (error) {
      if (mounted) setState(() => message = 'Blueprint mapping could not be confirmed. $error');
    } finally {
      if (mounted) setState(() => mapping = false);
    }
  }

  Future<void> openServerBuilder(int step) async {
    final controller = widget.controller;
    if (controller.saving) return;
    if (!controller.serverSaved && !controller.draft.approved &&
        !await controller.save(ref.read(apiClientProvider))) {
      if (mounted) setState(() => message = 'Save the Studio draft before opening the server workflow.');
      return;
    }
    if (mounted) context.go('/projects/${widget.projectId}/builder/$step');
  }

  Future<void> previewProjection() async {
    if (projecting) return;
    setState(() => projecting = true);
    final controller = widget.controller;
    final api = ref.read(apiClientProvider);
    try {
      if (!controller.serverSaved && !controller.draft.approved &&
          !await controller.save(api)) {
        if (mounted) setState(() => message = 'Save the Studio draft before requesting the projection.');
        return;
      }
      if (!mounted) return;
      final preview = await StudioBlueprintRepository(api).projectDraft(widget.projectId);
      if (!mounted) return;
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
      if (mounted) setState(() => message = 'Studio Blueprint projection unavailable: $error');
    } finally {
      if (mounted) setState(() => projecting = false);
    }
  }

  Future<void> exportDraft()async{
    setState(()=>exporting=true);
    try{
      final archive=buildStudioDraftZip(widget.controller.draft,widget.projectId);
      ref.read(downloadPortProvider).saveZip('REQVIORA_${widget.projectId}_SecondBrain_DRAFT.zip',archive.bytes);
      if(mounted)setState(()=>message='Downloaded ${archive.fileNames.length} working-draft files. Not an officially approved revision.');
    }catch(e){if(mounted)setState(()=>message='Export failed: $e');}
    finally{if(mounted)setState(()=>exporting=false);}
  }
  Future<void> copySummary()async{
    final d=widget.controller.draft;
    await Clipboard.setData(ClipboardData(text:'${d.name}\n${d.idea}\nPlatform: ${d.target}\nScreens: ${d.screens.map((s)=>s.name).join(', ')}'));
    if(mounted)setState(()=>message='Project summary copied.');
  }
  Future<void> share()async{
    final email=TextEditingController();
    String role='Viewer';
    bool sending=false;
    String? error;
    await showDialog<void>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,rebuild)=>AlertDialog(
      title:const Text('Share project access'),content:SizedBox(width:440,child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Invite a verified collaborator. Actual access is granted only by the authenticated backend invitation flow.',style:TextStyle(color:muted,fontSize:12)),const SizedBox(height:14),
        TextField(controller:email,keyboardType:TextInputType.emailAddress,decoration:const InputDecoration(labelText:'Email address')),
        const SizedBox(height:12),DropdownButtonFormField<String>(initialValue:role,decoration:const InputDecoration(labelText:'Project role'),items:const [DropdownMenuItem(value:'Viewer',child:Text('Viewer · read only')),DropdownMenuItem(value:'Editor',child:Text('Editor · edit draft'))],onChanged:(v)=>rebuild(()=>role=v??role)),
        if(error!=null)Padding(padding:const EdgeInsets.only(top:12),child:Text(error!,style:const TextStyle(color:Colors.red,fontSize:12))),
      ])),actions:[TextButton(onPressed:sending?null:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:sending?null:()async{
        if(!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.text.trim())){rebuild(()=>error='Enter a valid email.');return;}
        rebuild(()=>sending=true);
        try{
          await ref.read(apiClientProvider).post('/api/projects/${widget.projectId}/invitations',{'recipientEmail':email.text.trim(),'role':role});
          if(ctx.mounted){Navigator.pop(ctx);if(mounted)setState(()=>message='Invitation record created by the backend. Email delivery depends on mail configuration.');}
        }catch(_){if(ctx.mounted)rebuild((){error='Backend invitation unavailable or you lack project-owner access.';sending=false;});}
      },child:Text(sending?'Sending…':'Send invitation'))],
    )));
    email.dispose();
  }
}
