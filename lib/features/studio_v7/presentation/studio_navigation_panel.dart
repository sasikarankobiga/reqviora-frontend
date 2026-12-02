import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_flow_map_v9.dart';

class StudioNavigationPanel extends StatefulWidget {
  const StudioNavigationPanel({super.key,required this.controller});
  final StudioController controller;
  @override
  State<StudioNavigationPanel> createState()=>_StudioNavigationPanelState();
}
class _StudioNavigationPanelState extends State<StudioNavigationPanel> {
  @override
  Widget build(BuildContext context) {
    final c=widget.controller,d=c.draft;
    return studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading('Screen Flow & Route Map',subtitle:'Visualize your selected screens and define how people navigate between them.'),
      const SizedBox(height:15),
      StudioFlowMapV9(draft:d),
      const SizedBox(height:16),
      FilledButton.icon(onPressed:d.screens.isEmpty?null:()=>_edit(context,c),icon:const Icon(Icons.add_link),label:const Text('Add Navigation Action')),
      const SizedBox(height:8),
      for(final rule in List<StudioRule>.of(d.rules)) if(rule.action=='Navigate') Padding(padding:const EdgeInsets.only(bottom:6),child:ListTile(
        shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(10)),tileColor:const Color(0xFFF9F8FE),
        title:Text('${d.screens.where((s)=>s.id==rule.screenId).map((s)=>s.name).firstOrNull??'Missing source'} → ${d.screens.where((s)=>s.id==rule.target).map((s)=>s.name).firstOrNull??'Missing destination'}'),
        subtitle:Text('On ${rule.source} tap'),trailing:Row(mainAxisSize:MainAxisSize.min,children:[
          IconButton(tooltip:'Edit route',icon:const Icon(Icons.edit_outlined),onPressed:()=>_edit(context,c,existing:rule)),
          IconButton(tooltip:'Remove route',icon:const Icon(Icons.delete_outline),onPressed:()=>c.change(()=>d.rules.remove(rule))),
        ]))),
      const Divider(height:22),
      const Text('Route Health',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
      const SizedBox(height:10),
      Row(children:[Icon(d.screens.isNotEmpty?Icons.check_circle:Icons.warning_amber_outlined,
        color:d.screens.isNotEmpty?Colors.green:Colors.orange,size:18),
        const SizedBox(width:8),Text('${d.screens.length} selected screen(s)',style:const TextStyle(fontSize:12))]),
      const SizedBox(height:8),
      Row(children:[Icon(d.rules.where((r)=>r.action=='Navigate' && !d.screens.any((s)=>s.id==r.target)).isEmpty
        ?Icons.check_circle:Icons.error_outline,
        color:d.rules.where((r)=>r.action=='Navigate' && !d.screens.any((s)=>s.id==r.target)).isEmpty
          ?Colors.green:Colors.orange,size:18),const SizedBox(width:8),
        const Text('Navigation references checked',style:TextStyle(fontSize:12))]),
      if(d.rules.where((r)=>r.action=='Navigate').isEmpty)
        const Text('No route selected. Add explicit routes or keep a single-screen prototype.',style:TextStyle(color:muted,fontSize:12)),
    ]));
  }

  Future<void> _edit(BuildContext context,StudioController c,{StudioRule? existing}) async {
    final d=c.draft;
    if(d.screens.isEmpty)return;
    String from=existing?.screenId??d.screens.first.id;
    String to=existing?.target??d.screens.last.id;
    String button=existing?.source??'Primary button';
    final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,rebuild)=>AlertDialog(
      title:Text(existing==null?'Create navigation route':'Edit navigation route'),
      content:SizedBox(width:450,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(initialValue:from,decoration:const InputDecoration(labelText:'Source screen'),items:[for(final s in d.screens)DropdownMenuItem(value:s.id,child:Text(s.name))],onChanged:(v)=>rebuild(()=>from=v??from)),
        const SizedBox(height:10),
        TextFormField(initialValue:button,decoration:const InputDecoration(labelText:'Trigger component'),onChanged:(v)=>button=v),
        const SizedBox(height:10),
        DropdownButtonFormField<String>(initialValue:d.screens.any((s)=>s.id==to)?to:d.screens.first.id,decoration:const InputDecoration(labelText:'Destination'),items:[for(final s in d.screens)DropdownMenuItem(value:s.id,child:Text(s.name))],onChanged:(v)=>rebuild(()=>to=v??to)),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save route'))],
    )));
    if(ok!=true)return;
    c.change((){
      if(existing==null){d.rules.add(StudioRule(screenId:from,source:button.trim().isEmpty?'Primary button':button.trim(),target:to));}
      else{existing.screenId=from;existing.source=button;existing.target=to;}
    });
  }
}
