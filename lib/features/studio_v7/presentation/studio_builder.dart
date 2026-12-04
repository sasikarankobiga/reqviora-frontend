import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../domain/studio_state.dart';
import 'studio_shell.dart';
import 'studio_ui.dart';
import 'studio_design.dart';
import 'studio_review.dart';
import 'studio_identity.dart';
import '../domain/studio_suggestions.dart';
import '../domain/studio_layout_seed.dart';
import 'studio_visual_canvas.dart';
import 'studio_pack_library.dart';
import 'studio_interactions_v10.dart';
import 'studio_live_preview.dart';
import 'studio_step_health.dart';
import 'studio_theme_panel.dart';
import 'studio_brand_assets.dart';
import 'studio_ai_prompt.dart';
import 'studio_preview_dialog.dart';

class StudioBuilderPage extends ConsumerStatefulWidget {
  const StudioBuilderPage({super.key,required this.projectId,required this.step});
  final String projectId;
  final int step;
  @override
  ConsumerState<StudioBuilderPage> createState()=>_StudioBuilderPageState();
}
class _StudioBuilderPageState extends ConsumerState<StudioBuilderPage>{
  int substep=0;
  int selectedScreen=0;
  String templateChoice='Standard';
  bool nextBusy=false;
  String? notice;
  @override
  void initState(){super.initState();Future.microtask(()=>studioFor(widget.projectId).load(ref.read(apiClientProvider)));}
  @override
  void didUpdateWidget(StudioBuilderPage old){super.didUpdateWidget(old);if(old.step!=widget.step){substep=0;selectedScreen=0;notice=null;}}
  void update(StudioController c,VoidCallback f)=>c.change(f);

  Future<void> next(StudioController c) async {
    final d=c.draft;
    if(widget.step==1 && d.audiences.isEmpty && d.audience.trim().isEmpty){message('Add a target audience before continuing.');return;}
    if(widget.step==2){
      if(d.screens.isEmpty){message('Choose at least one screen.');return;}
      if(substep==0){setState((){substep=1;selectedScreen=0;});return;}
      if(substep==1){
        if(d.screens.any((s)=>s.features.isEmpty)){message('Add at least one feature to every screen.');return;}
        c.change((){for(final screen in d.screens.where((s)=>!s.generated)) {
          seedStudioLayout(screen);
        }});
        setState(()=>substep=2);return;
      }
    }
    if(widget.step==6&&d.rules.any((r)=>r.action=='Navigate' && !d.screens.any((s)=>s.id==r.target))){message('One navigation action has no valid destination.');return;}
    if(nextBusy)return;
    if (d.approved) {
      context.go('/projects/${widget.projectId}/studio/${(widget.step+1).clamp(1,8)}');
      return;
    }
    if (c.saving) return;
    final projectId = widget.projectId;
    final currentStep = widget.step;
    final nextStep = (currentStep + 1).clamp(1, 8).toInt();

    setState(() => nextBusy = true);

    final saved = await c.save(
      ref.read(apiClientProvider),
      advanceToStep: currentStep <= d.highestStep
          ? nextStep
          : d.highestStep,
    );

    if (!mounted) return;
    setState(() => nextBusy = false);

    if (widget.projectId != projectId ||
        widget.step != currentStep ||
        !identical(studioFor(projectId), c)) {
      return;
    }

    if (!saved) {
      message('Save failed. Please retry.');
      return;
    }

    if (nextStep > c.draft.highestStep) {
      message('Complete the previous steps before continuing.');
      return;
    }

    context.go('/projects/$projectId/studio/$nextStep');
  }
  void message(String text){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(text)));}
  Widget navigation(
    StudioController c, {
    bool hideNext = false,
    String? nextTitle,
  }) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed: nextBusy || c.saving ? null : () {
            if (widget.step == 1) {
              context.go('/projects/${widget.projectId}/studio/input');
            } else if (widget.step == 2 && substep > 0) {
              setState(() => substep--);
            } else {
              context.go('/projects/${widget.projectId}/studio/${widget.step - 1}');
            }
          },
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: const Text('Back'),
        ),
        OutlinedButton.icon(
          onPressed: nextBusy || c.saving || c.draft.approved
              ? null
              : () async {
                  final projectId = widget.projectId;
                  final step = widget.step;
                  final ok = await c.save(ref.read(apiClientProvider));
                  if (mounted &&
                      widget.projectId == projectId &&
                      widget.step == step &&
                      identical(studioFor(projectId), c)) {
                    message(ok
                        ? 'Draft saved successfully'
                        : 'Save failed. Export a draft ZIP to keep a copy.');
                  }
                },
          icon: const Icon(Icons.cloud_upload_outlined, size: 18),
          label: const Text('Save draft'),
        ),
        if (!hideNext)
          FilledButton.icon(
            onPressed: nextBusy || c.saving ? null : () => next(c),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: Text(nextBusy ? 'Saving...' : nextTitle ?? 'Save & continue'),
          ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context){
    final c=studioFor(widget.projectId);
    final step=widget.step.clamp(1,8).toInt();
    return StudioShell(projectId:widget.projectId,title:'Builder  /  ${studioSteps[step-1]}',step:step,child:AnimatedBuilder(animation:c,builder:(context,_){
      if(c.loading||!c.loaded)return const Center(child:Padding(padding:EdgeInsets.all(66),child:CircularProgressIndicator()));
      if(step==2 && !c.draft.screenSuggestionsShown && c.draft.screens.isEmpty){WidgetsBinding.instance.addPostFrameCallback((_){if(mounted)c.ensureSuggestedScreens();});}
      Widget content=switch(step){
        1=>StudioIdentityPanel(controller:c),
        2=>Column(children:[_screens(c),if(substep!=2)...[const SizedBox(height:12),StudioAiPrompt(key: ValueKey('studio-ai-${c.projectId}'),controller:c)]]),
        3=>StudioThemePanel(controller:c),
        4=>StudioBrandAssets(controller:c),
        5=>StudioPackLibrary(controller:c),
        6=>Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          StudioVisualCanvas(controller:c),
          const SizedBox(height: 14),
          StudioInteractionsV10(controller:c),
        ]),
        7=>StudioDesignWorkspace(controller:c,onContinue:()=>next(c)),
        _=>StudioReviewPage(projectId:widget.projectId,controller:c),
      };
      return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Wrap(spacing: 10, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          studioTag('STEP $step OF 8'),
          Text('${((step/8)*100).round()}% journey', style: const TextStyle(color: muted, fontSize: 12)),
          OutlinedButton.icon(
            key: const ValueKey('studio-step-preview'),
            onPressed: () => showStudioPreview(context, c, step),
            icon: const Icon(Icons.visibility_outlined, size: 17),
            label: const Text('Live preview'),
          ),
        ]),
        const SizedBox(height:13),heading('Step $step — ${studioSteps[step-1]}',subtitle:const [
          'Define audience, identity, scope and project requirements.',
          'Screens → features → summary.',
          'Choose project-only colours, light or dark mode and typography.',
          'Manage the project logo, illustrations and brand images.',
          'Choose component styles and navigation placement.',
          'Connect screens and configure component behaviors.',
          'Edit complete mockups, layers, properties and action routes.',
          'Review each section, validate and export project references.',
        ][step-1]),
        if (step != 2 && step < 7 && c.canUseServerAi)
          Align(alignment: Alignment.centerRight, child: TextButton.icon(
            icon: const Icon(Icons.auto_awesome, size: 17),
            label: const Text('Gemini suggestions'),
            onPressed: () => showDialog<void>(
              context: context, builder: (ctx) => Dialog(
                child: SizedBox(width: 580, child: SingleChildScrollView(
                  child: StudioAiPrompt(controller: c, step: step),
                )),
              ),
            ),
          )),
        if (c.draft.approved) const Padding(padding: EdgeInsets.only(top: 10), child: Text('Approved revision — read-only.')),
        const SizedBox(height:22),
        if(step>=3&&step<=6 && MediaQuery.sizeOf(context).width>=1360)
          Expanded(child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Expanded(child:SingleChildScrollView(child:Column(children:[content,const SizedBox(height:12),StudioStepHealth(controller:c,step:step)]))),
            const SizedBox(width:14),SizedBox(width:320,child:SingleChildScrollView(child:StudioLivePreview(controller:c,interactive:step==6))),
          ]))
        else if(step>=3&&step<=6) Column(children:[content,const SizedBox(height:12),StudioLivePreview(controller:c,interactive:step==6),const SizedBox(height:12),StudioStepHealth(controller:c,step:step)])
        else content,
        if(step<7)navigation(c,nextTitle:step==2&&substep==0?'Continue: features':step==2&&substep==1?'Continue: summary':null),
      ]);
    }));
  }

  Future<void> applyStarterTemplate(StudioController c,String size) async {
    final d=c.draft;
    final revision=c.localRevision;
    final projectId=widget.projectId;
    if (d.approved || c.saving || nextBusy) {
      return;
    }
    if(d.screens.isNotEmpty) {
      final confirmed=await confirmAction(context,'Replace selected screens?',
        'Applying a template replaces current screens and navigation rules. Create a local snapshot first if you want to keep this version.');
      if (!confirmed || !mounted) {
        return;
      }
    }
    if (!mounted ||
        widget.projectId != projectId ||
        !identical(c.draft, d) ||
        c.localRevision != revision ||
        d.approved ||
        c.saving ||
        nextBusy) {
      return;
    }
    final all=suggestScreensForDraft(d);
    final count=size=='Starter'?4:size=='Standard'?6:all.length;
    update(c,(){
      d.screens.clear();d.rules.clear();d.screenSuggestionsShown=true;
      for(final name in all.take(count)){
        d.screens.add(StudioScreen(id:c.newId(),name:name,
          features:<String>[]));
      }
    });
    setState(()=>templateChoice=size);
  }

  Future<void> _viewKit(StudioController c,String size) async {
    final originalDraft=c.draft;
    final revision=c.localRevision;
    final projectId=widget.projectId;
    final list=suggestScreensForDraft(c.draft);
    final count=size=='Starter'?4:size=='Standard'?6:list.length;
    await showDialog<void>(context:context,builder:(ctx)=>AlertDialog(
      title:Text('$size · Template contents'),
      content:SizedBox(width:430,child:SingleChildScrollView(child:Column(
        mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(templateDescriptions[size]??''),const SizedBox(height:12),
          for(final name in list.take(count))ListTile(title:Text(name),subtitle:Text(suggestFeaturesForDraft(c.draft,name).take(4).join(', '))),
        ]))),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Close')),
          FilledButton(
            onPressed: originalDraft.approved ? null : () {
              Navigator.pop(ctx);
              if (!mounted ||
                  widget.projectId != projectId ||
                  !identical(c.draft, originalDraft) ||
                  c.localRevision != revision ||
                  c.draft.approved ||
                  c.saving) {
                return;
              }
              applyStarterTemplate(c,size);
            },
            child:const Text('Apply template'),
          )],
    ));
  }

  Widget _templateChoices(StudioController c) {
    return studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading('Start from a screen kit',subtitle:'Choose a starting size for your selected industry. Every suggested screen and feature remains editable.'),
      const SizedBox(height:13),
      LayoutBuilder(builder:(context,box)=>Wrap(spacing:10,runSpacing:10,children:[
        for(final t in <(String,String,IconData)>[
          ('Starter',templateDescriptions['Starter']!,Icons.bolt_outlined),
          ('Standard',templateDescriptions['Standard']!,Icons.view_quilt_outlined),
          ('Complete',templateDescriptions['Complete']!,Icons.layers_outlined),
        ]) SizedBox(width:box.maxWidth>=670?(box.maxWidth-24)/3:box.maxWidth,
          child:InkWell(onTap:()=>applyStarterTemplate(c,t.$1),borderRadius:BorderRadius.circular(12),child:Container(
            padding:const EdgeInsets.all(13),decoration:BoxDecoration(color:templateChoice==t.$1?const Color(0xFFF6F3FF):Colors.white,
              border:Border.all(color:templateChoice==t.$1?violet:border),borderRadius:BorderRadius.circular(12)),
            child:Row(children:[Icon(t.$3,color:violet,size:21),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
              Text(t.$1,style:const TextStyle(fontWeight:FontWeight.w800,fontSize:12,color:ink)),
              Text(t.$2,style:const TextStyle(color:muted,fontSize:10)),
            ])),IconButton(tooltip:'View details',icon:const Icon(Icons.info_outline,size:18),onPressed:()=>_viewKit(c,t.$1))]))))
      ])),
    ]));
  }

  Widget _screens(StudioController c){
    final d=c.draft;
    if(substep==0){
      final recommended=suggestScreensForDraft(d);
      return Column(children:[_templateChoices(c),const SizedBox(height:14),studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading('Choose screens',subtitle:'Suggested for ${d.category}. Rename, add or remove anything — these are suggestions, not fixed requirements.',trailing:studioTag('${d.screens.length} selected')),
        const SizedBox(height:18),
        Wrap(spacing:9,runSpacing:9,children:[for(final name in recommended) FilterChip(
          label:Text(name),selected:d.screens.any((s)=>s.name==name),avatar:Icon(d.screens.any((s)=>s.name==name)?Icons.check_circle:Icons.add_circle_outline,size:17),
          onSelected:(chosen)=>update(c,(){if(chosen){d.screens.add(StudioScreen(id:c.newId(),name:name,features:<String>[]));}else{final removed=d.screens.where((s)=>s.name==name).map((e)=>e.id).toSet();d.screens.removeWhere((s)=>removed.contains(s.id));d.rules.removeWhere((r)=>removed.contains(r.screenId)||removed.contains(r.target));}}),
        )]),
        const SizedBox(height:22),heading('Selected screens',subtitle:'Tap edit to rename or remove. Order is the initial screen flow.',trailing:OutlinedButton.icon(onPressed:()async{final t=await editText(context,title:'Add custom screen',hint:'e.g. Lost Book Report');if(t!=null)update(c,()=>d.screens.add(StudioScreen(id:c.newId(),name:t,features:<String>[])));},icon:const Icon(Icons.add,size:18),label:const Text('Add screen'))),
        const SizedBox(height:15),if(d.screens.isEmpty)const Text('Select at least one screen.',style:TextStyle(color:muted)),
        for(final s in d.screens)Padding(padding:const EdgeInsets.only(bottom:8),child:studioCard(padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),color:const Color(0xFFFDFDFF),child:Row(children:[const Icon(Icons.smartphone_outlined,color:violet,size:19),const SizedBox(width:10),Expanded(child:Text(s.name,style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12))),Flexible(
  child: Text(
    '${s.features.length} features',
    style: const TextStyle(color: muted, fontSize: 11),
    softWrap: true,
  ),
),IconButton(tooltip:'Rename',onPressed:()async{final name=await editText(context,title:'Rename screen',initial:s.name);if(name!=null)update(c,()=>s.name=name);},icon:const Icon(Icons.edit_outlined,color:muted,size:18)),IconButton(tooltip:'Remove',onPressed:()=>update(c,(){d.screens.remove(s);d.rules.removeWhere((r)=>r.screenId==s.id||r.target==s.id);}),icon:const Icon(Icons.delete_outline,color:Colors.redAccent,size:18))]))),
      ]))]);
    }
    if(d.screens.isEmpty)return studioCard(child:const Text('No screens selected. Go back to choose screens.'));
    if(substep==2) {
      return studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading('Screens & Features Summary',subtitle:'Review your selected screens and confirmed features.'),
      const SizedBox(height:10),...d.screens.map((s)=>ListTile(title:Text(s.name),subtitle:Text(s.features.join(', ')),
        onTap:()=>c.change(()=>d.selectedScreenId=s.id))),
    ]));
    }
    if(selectedScreen>=d.screens.length)selectedScreen=0;
    final s=d.screens[selectedScreen];
    final suggested=suggestFeaturesForDraft(d,s.name);
    final editor=studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading('${s.name} · features',subtitle:'Only the items you confirm will be included in the screen design.'),const SizedBox(height:16),
      Wrap(spacing:8,runSpacing:8,children:[for(final f in suggested)FilterChip(label:Text(f),selected:s.features.contains(f),onSelected:(chosen)=>update(c,(){if(chosen){if(!s.features.contains(f))s.features.add(f);}else{s.features.remove(f);}s.generated=false;}))]),
      const SizedBox(height:18),heading('Confirmed features',trailing:OutlinedButton.icon(onPressed:()async{final v=await editText(context,title:'Add custom feature',hint:'e.g. Request a book');if(v!=null)update(c,(){s.features.add(v);s.generated=false;});},icon:const Icon(Icons.add,size:17),label:const Text('Add feature'))),const SizedBox(height:14),
      if(s.features.isEmpty)const Text('Add at least one feature.',style:TextStyle(color:Colors.redAccent)),
      Wrap(spacing:8,runSpacing:8,children:[for(final f in List<String>.of(s.features))EditableChip(label:f,onRemove:()=>update(c,(){s.features.remove(f);s.generated=false;}),onEdit:()async{final v=await editText(context,title:'Rename feature',initial:f);if(v!=null)update(c,(){final i=s.features.indexOf(f);if(i>=0)s.features[i]=v;s.generated=false;});})]),
    ]));
    final sidebar=studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading('Screens',subtitle:'Pick a screen to customize its features.'),const SizedBox(height:12),for(int i=0;i<d.screens.length;i++)Padding(padding:const EdgeInsets.only(bottom:6),child:ListTile(
        selected:selectedScreen==i,selectedTileColor:const Color(0xFFF0EBFF),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),title:Text(d.screens[i].name,style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700)),trailing:d.screens[i].features.isNotEmpty?const Icon(Icons.check_circle_outline,color:Color(0xFF0D9770),size:16):null,onTap:(){setState(()=>selectedScreen=i);c.change(()=>d.selectedScreenId=d.screens[i].id);},
      )),
    ]));
    return LayoutBuilder(builder:(context,size)=>size.maxWidth>800?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:265,child:sidebar),const SizedBox(width:15),Expanded(child:editor)]):Column(children:[sidebar,const SizedBox(height:12),editor]));
  }

}
