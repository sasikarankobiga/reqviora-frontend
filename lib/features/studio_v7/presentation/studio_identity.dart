import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import '../domain/studio_suggestions.dart';
import 'studio_ui.dart';

class StudioIdentityPanel extends StatefulWidget {
  const StudioIdentityPanel({super.key,required this.controller});
  final StudioController controller;
  @override
  State<StudioIdentityPanel> createState()=>_StudioIdentityPanelState();
}

class _StudioIdentityPanelState extends State<StudioIdentityPanel> {
  final input=TextEditingController();
  @override
  void dispose(){input.dispose();super.dispose();}
  @override
  Widget build(BuildContext context){
    final c=widget.controller,d=c.draft;
    void add(String label){final v=label.trim();if(v.isEmpty)return;
      c.change((){if(!d.audiences.any((a)=>a.toLowerCase()==v.toLowerCase()))d.audiences.add(v);
        d.audience=d.audiences.join(', ');});input.clear();}
    return studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading('Project Identity & Audience',subtitle:'Define your project identity, purpose, platform and target audience.'),
      const SizedBox(height:14),
      LayoutBuilder(builder: (ctx, size) => Wrap(spacing:12,runSpacing:12,children:[
        SizedBox(width:size.maxWidth>800?(size.maxWidth-12)/2:size.maxWidth,
          child: TextFormField(key:ValueKey('name-${c.projectId}'),
            initialValue:d.name,
            decoration:const InputDecoration(labelText:'Project Name *',
              prefixIcon: Icon(Icons.inventory_2_outlined)),
            onChanged:(v)=>c.change(()=>d.name=v))),
        SizedBox(width:size.maxWidth>800?(size.maxWidth-12)/2:size.maxWidth,
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue:categories.contains(d.category)?d.category:'Other',
            decoration:const InputDecoration(labelText:'Category *',
              prefixIcon:Icon(Icons.category_outlined)),
            items:[for(final k in categories)DropdownMenuItem(value:k,child:Text(k,overflow:TextOverflow.ellipsis))],
            onChanged:(v)=>c.change(()=>d.category=v??d.category))),
      ])),
      const SizedBox(height:13),
      TextFormField(key:ValueKey('idea-${c.projectId}'),initialValue:d.idea,maxLines:4,decoration:const InputDecoration(labelText:'Project requirements & purpose',hintText:'Describe the users, main jobs and expected workflow'),onChanged:(v)=>c.change(()=>d.idea=v)),
      const SizedBox(height:16),
      const Text('Target Platform *',style:TextStyle(fontSize:13,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Wrap(spacing:10,runSpacing:10,children:[
        for(final platform in ['Mobile','Web','Desktop'])
          FilterChip(label: Text(platform),
            avatar:Icon(platform=='Mobile'?Icons.smartphone_outlined:
              platform=='Web'?Icons.laptop_outlined:Icons.desktop_windows_outlined,
              size:18,color:violet),
            selected:d.targets.contains(platform),
            onSelected:(selected)=>c.change((){
              if(selected){if(!d.targets.contains(platform))d.targets.add(platform);}
              else if(d.targets.length>1){d.targets.remove(platform);}
              d.target=d.targets.first;
            })),
      ]),
      if(d.targets.contains('Web')) Padding(padding:const EdgeInsets.only(top:12),
        child: DropdownButtonFormField<String>(
            isExpanded: true,
          initialValue:['Default (recommended)','HTML / CSS / JavaScript','Angular',
            'React','Vue','Flutter Web'].contains(d.webStack)?d.webStack:'Default (recommended)',
          decoration:const InputDecoration(labelText:'Preferred web technology',
            helperText:'Default is recommended if you are unsure.'),
          items:[for(final t in ['Default (recommended)','HTML / CSS / JavaScript',
            'Angular','React','Vue','Flutter Web'])DropdownMenuItem(value:t,child:Text(t,overflow:TextOverflow.ellipsis))],
          onChanged:(v)=>c.change(()=>d.webStack=v??d.webStack))),
      const SizedBox(height:22),
      const Text('Target Audiences',style:TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
      const SizedBox(height:6),
      const Text('Select suggestions, or add your own groups.',
        style:TextStyle(fontSize:11,color:muted)),
      const SizedBox(height:10),
      const Text('Suggested audiences',style:TextStyle(fontSize:12,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Wrap(spacing:8,runSpacing:8,children:[for(final name in audienceSuggestions(d))FilterChip(label:Text(name),selected:d.audiences.contains(name),onSelected:(v)=>v?add(name):c.change((){d.audiences.remove(name);d.audience=d.audiences.join(', ');}))]),
      const SizedBox(height:15),
      Row(children:[Expanded(child:TextField(controller:input,decoration:const InputDecoration(labelText:'Custom audience',hintText:'e.g. Independent tutors'),onSubmitted:add)),const SizedBox(width:9),FilledButton.icon(onPressed:()=>add(input.text),icon:const Icon(Icons.add,size:18),label:const Text('Add'))]),
      const SizedBox(height:13),
      Wrap(spacing:6,runSpacing:6,children:[for(final audience in d.audiences)EditableChip(label:audience,onRemove:()=>c.change((){d.audiences.remove(audience);d.audience=d.audiences.join(', ');}),onEdit:()async{
        final edited=await editText(context,title:'Edit audience',initial:audience);
        if (!mounted || !context.mounted || edited == null || !identical(c.draft, d) || d.approved) return;
        final value = edited.trim();
        if (value.isEmpty) return;
        final index = d.audiences.indexOf(audience);
        if (index < 0) return;
        final duplicate = d.audiences.asMap().entries.any(
          (entry) => entry.key != index &&
              entry.value.trim().toLowerCase() == value.toLowerCase(),
        );
        if (duplicate) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('This audience already exists.')),
          );
          return;
        }
        c.change(() {
          d.audiences[index] = value;
          d.audience = d.audiences.join(', ');
        });
      })]),
      const SizedBox(height:15),
      Wrap(spacing:7,children:[studioTag('Platform: ${d.targets.join(' + ')}'),studioTag('Technology: ${d.webStack}'),studioTag('Selected: ${d.audiences.length}')]),
    ]));
  }
}
