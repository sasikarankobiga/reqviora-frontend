import 'package:flutter/material.dart';
import '../../../core/auth/auth_session.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_builder_labels.dart';
class StudioInteractionsV10 extends StatelessWidget{
 const StudioInteractionsV10({super.key,required this.controller});final StudioController controller;
 static const actions=['Popup','Toast','Validation','Loading','Show / hide','Enable / disable','No action'];
 Future<void> rule(BuildContext context,StudioScreen screen,{StudioRule? existing,String? suggested})async{
 final d=controller.draft;
 final revision=controller.localRevision;
 final generation=authSession.generation;
 final selectedScreenId=d.selectedScreenId;
 if(d.approved || controller.saving || !d.screens.contains(screen)) {
   return;
 }
 final sources={...screen.features,...screen.elements}.toList();if(sources.isEmpty)return;
 String source=existing?.source??sources.first,action=existing?.action??suggested??'Popup',message=existing?.message??'',target=existing?.target??'';
 if (!actions.contains(action)) action='Popup';
 if(!sources.contains(source))sources.add(source);
 if(target.isEmpty||!sources.contains(target))target=sources.first;
 final ok=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,refresh)=>AlertDialog(title:Text(studioBuilderLabel(ctx, existing==null?'Add behavior':'Edit behavior')),scrollable:true,content:SizedBox(width:440,child:Column(mainAxisSize:MainAxisSize.min,children:[
 DropdownButtonFormField<String>(initialValue:source,isExpanded:true,items:[for(final s in sources)DropdownMenuItem(value:s,child:Text(s))],onChanged:(v)=>refresh(()=>source=v!)),const SizedBox(height:10),
 DropdownButtonFormField<String>(initialValue:actions.contains(action)?action:'Popup',items:[for(final a in actions)DropdownMenuItem(value:a,child:Text(studioBuilderLabel(ctx,a)))],onChanged:(v)=>refresh(()=>action=v!)),const SizedBox(height:10),TextFormField(initialValue:message,decoration:InputDecoration(labelText:studioBuilderLabel(ctx,'Feedback / state message')),onChanged:(v)=>message=v),
 if(action=='Show / hide'||action=='Enable / disable')... [const SizedBox(height:10),DropdownButtonFormField<String>(initialValue:target,decoration:InputDecoration(labelText:studioBuilderLabel(ctx,'Affected component')),isExpanded:true,items:[for(final s in sources)DropdownMenuItem(value:s,child:Text(s))],onChanged:(v)=>refresh(()=>target=v!))],
 ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(studioBuilderLabel(ctx,'Cancel'))),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(studioBuilderLabel(ctx,'Save')))])));
 if (ok != true ||
     !context.mounted ||
     !identical(d, controller.draft) ||
     authSession.generation != generation ||
     d.selectedScreenId != selectedScreenId ||
     controller.localRevision != revision ||
     controller.saving ||
     d.approved ||
     !d.screens.contains(screen) ||
     (existing != null && !d.rules.contains(existing))) {
   return;
 }
 final currentSources = {...screen.features, ...screen.elements};
 if (!actions.contains(action) || !currentSources.contains(source) ||
     ((action == 'Show / hide' || action == 'Enable / disable') &&
      !currentSources.contains(target))) {
   return;
 }
 if(d.rules.any((r)=>r!=existing&&r.screenId==screen.id&&r.source==source&&r.action!='Navigate')){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(studioBuilderLabel(context,'A behavior already exists for this component. Edit it instead.'))));return;}
 controller.change((){final r=existing??StudioRule(screenId:screen.id,source:source);r.source=source;r.action=action;r.target=action=='Show / hide'||action=='Enable / disable'?target:'';r.message=message.trim().isEmpty?action:message;if(existing==null)d.rules.add(r);});
 }
 List<String> _suggestions(StudioScreen s){final value='${s.name} ${s.features.join(' ')}'.toLowerCase();return <String>['Popup','Toast',if(value.contains('form')||value.contains('sign')||value.contains('password')||value.contains('input')||value.contains('email'))'Validation','Loading',if(value.contains('password')||value.contains('filter')||value.contains('menu'))'Show / hide','Enable / disable'];}
 @override Widget build(BuildContext context){final d=controller.draft;final screen=d.screens.where((s)=>s.id==d.selectedScreenId).firstOrNull??d.screens.firstOrNull;if(screen==null)return studioCard(child:Text(studioBuilderLabel(context,'Select screens first.')));
 final rules=d.rules.where((r)=>r.screenId==screen.id&&r.action!='Navigate').toList();return Column(children:[studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[heading(studioBuilderLabel(context, 'Component behaviors'),subtitle:studioBuilderLabel(context, 'Configure how components respond after connecting your screens above.'),trailing:FilledButton.icon(onPressed:d.approved || controller.saving ? null :()=>rule(context,screen),icon:const Icon(Icons.add),label:Text(studioBuilderLabel(context,'Add rule')))),const SizedBox(height:12),DropdownButtonFormField<String>(key:ValueKey(screen.id),initialValue:screen.id,isExpanded:true,decoration:InputDecoration(labelText:studioBuilderLabel(context,'Configure screen')),items:[for(final s in d.screens)DropdownMenuItem(value:s.id,child:Text(s.name))],onChanged:d.approved || controller.saving ? null :(v)=>controller.change(()=>d.selectedScreenId=v!)),const SizedBox(height:12),Text(studioBuilderLabel(context,'Suggested behaviors')),Wrap(spacing:7,runSpacing:7,children:[for(final a in _suggestions(screen))ActionChip(label:Text(studioBuilderLabel(context,a)),onPressed:d.approved || controller.saving ? null :()=>rule(context,screen,suggested:a))]),const Divider(),if(rules.isEmpty)Text(studioBuilderLabel(context,'No behaviors configured yet.')),for(final r in rules)
          Material(
            color: Colors.transparent,
            child: ListTile(
              key: ValueKey('studio-behavior-${r.screenId}-${r.source}'),
              title: Text('${r.source} · ${studioBuilderLabel(context,r.action)}'),
              subtitle: Text(r.message),
              trailing: MediaQuery.sizeOf(context).width >= 600
                  ? Row(mainAxisSize: MainAxisSize.min, children: [
                      IconButton(tooltip: studioBuilderLabel(context, 'Edit'),
                        onPressed: d.approved || controller.saving ? null :
                            () => rule(context, screen, existing: r),
                        icon: const Icon(Icons.edit_outlined)),
                      IconButton(tooltip: studioBuilderLabel(context, 'Remove'),
                        onPressed: d.approved || controller.saving ? null :
                            () => controller.change(() => d.rules.remove(r)),
                        icon: const Icon(Icons.delete_outline)),
                    ])
                  : PopupMenuButton<String>(
                tooltip: '${studioBuilderLabel(context, 'Edit')} / '
                    '${studioBuilderLabel(context, 'Remove')}',
                enabled: !d.approved && !controller.saving,
                onSelected: (action) {
                  if (d.approved || controller.saving ||
                      !identical(controller.draft, d) || !d.rules.contains(r)) {
                    return;
                  }
                  if (action == 'edit') {
                    rule(context, screen, existing: r);
                  } else if (action == 'remove') {
                    controller.change(() => d.rules.remove(r));
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(studioBuilderLabel(context, 'Edit')),
                  ),
                  PopupMenuItem(
                    value: 'remove',
                    child: Text(studioBuilderLabel(context, 'Remove')),
                  ),
                ],
              ),
            ),
          ),
      ]))]);}
}
