import 'package:flutter/material.dart';
import '../../../core/auth/auth_session.dart';
import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';
import '../domain/studio_suggestions.dart';
import 'studio_ui.dart';
import 'studio_builder_labels.dart';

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
    final editable = !d.approved && !c.saving;
    void add(String label){if (!editable) return; final v=label.trim();if(v.isEmpty)return;
      c.change((){if(!d.audiences.any((a)=>a.toLowerCase()==v.toLowerCase()))d.audiences.add(v);
        d.audience=d.audiences.join(', ');});input.clear();}
    return studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading(uiText(context, 'Project Identity & Audience', 'திட்ட அடையாளமும் பயனர் குழுக்களும்'),subtitle:uiText(context, 'Define your project identity, purpose, platform and target audience.', 'திட்ட அடையாளம், நோக்கம், தளம் மற்றும் பயனர் குழுக்களை வரையறுக்கவும்.')),
      const SizedBox(height:14),
      LayoutBuilder(builder: (ctx, size) => Wrap(spacing:12,runSpacing:12,children:[
        SizedBox(width:size.maxWidth>800?(size.maxWidth-12)/2:size.maxWidth,
          child: TextFormField(key:ValueKey('name-${c.projectId}'),
            initialValue:d.name, enabled:editable,
            decoration:InputDecoration(labelText:uiText(context, 'Project Name *', 'திட்டப் பெயர் *'),
              prefixIcon: const Icon(Icons.inventory_2_outlined)),
            onChanged:(v)=>c.change(()=>d.name=v))),
        SizedBox(width:size.maxWidth>800?(size.maxWidth-12)/2:size.maxWidth,
          child: DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue:categories.contains(d.category)?d.category:'Other',
            decoration:InputDecoration(labelText:uiText(context, 'Category *', 'வகை *'),
              prefixIcon:const Icon(Icons.category_outlined)),
            items:[for(final k in categories)DropdownMenuItem(value:k,child:Text(studioBuilderLabel(context,k),overflow:TextOverflow.ellipsis))],
            onChanged:editable?(v)=>c.change(()=>d.category=v??d.category):null)),
      ])),
      const SizedBox(height:13),
      TextFormField(key:ValueKey('idea-${c.projectId}'),initialValue:d.idea,enabled:editable,maxLines:4,decoration:InputDecoration(labelText:uiText(context, 'Project requirements & purpose', 'திட்டத் தேவைகளும் நோக்கமும்'),hintText:uiText(context, 'Describe the users, main jobs and expected workflow', 'பயனர்கள், முக்கிய பணிகள் மற்றும் எதிர்பார்க்கப்படும் பணிப்பாய்வை விவரிக்கவும்')),onChanged:(v)=>c.change(()=>d.idea=v)),
      const SizedBox(height:16),
      Text(uiText(context, 'Target Platform *', 'இலக்கு தளம் *'),style:const TextStyle(fontSize:13,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Wrap(spacing:10,runSpacing:10,children:[
        for(final platform in ['Mobile','Web','Desktop'])
          FilterChip(label: Text(switch (platform) {
  'Mobile' => uiText(context, 'Mobile', 'கையடக்க சாதனம்'),
  'Web' => uiText(context, 'Web', 'இணையம்'),
  'Desktop' => uiText(context, 'Desktop', 'கணினி'),
  _ => platform,
}),
            avatar:Icon(platform=='Mobile'?Icons.smartphone_outlined:
              platform=='Web'?Icons.laptop_outlined:Icons.desktop_windows_outlined,
              size:18,color:violet),
            selected:d.targets.contains(platform),
            onSelected:editable?(selected)=>c.change((){
              if(selected){if(!d.targets.contains(platform))d.targets.add(platform);}
              else if(d.targets.length>1){d.targets.remove(platform);}
              d.target=d.targets.first;
            }):null),
      ]),
      if(d.targets.contains('Web')) Padding(padding:const EdgeInsets.only(top:12),
        child: DropdownButtonFormField<String>(
            isExpanded: true,
          initialValue:['Default (recommended)','HTML / CSS / JavaScript','Angular',
            'React','Vue','Flutter Web'].contains(d.webStack)?d.webStack:'Default (recommended)',
          decoration:InputDecoration(labelText:uiText(context, 'Preferred web technology', 'விருப்பமான இணையத் தொழில்நுட்பம்'),
            helperText:uiText(context, 'Default is recommended if you are unsure.', 'தெரியாவிட்டால் இயல்புநிலை பரிந்துரைக்கப்படுகிறது.')),
          items:[for(final t in ['Default (recommended)','HTML / CSS / JavaScript',
            'Angular','React','Vue','Flutter Web'])DropdownMenuItem(value:t,child:Text(
  t == 'Default (recommended)'
    ? uiText(context, 'Default (recommended)', 'இயல்புநிலை (பரிந்துரைக்கப்படுகிறது)')
    : t,
  overflow:TextOverflow.ellipsis))],
          onChanged:editable?(v)=>c.change(()=>d.webStack=v??d.webStack):null)),
      const SizedBox(height:22),
      Text(uiText(context, 'Target Audiences', 'இலக்கு பயனர் குழுக்கள்'),style:const TextStyle(fontSize:14,fontWeight:FontWeight.w800)),
      const SizedBox(height:6),
      Text(uiText(context, 'Select suggestions, or add your own groups.', 'பரிந்துரைகளைத் தேர்ந்தெடுக்கவும் அல்லது உங்கள் குழுக்களைச் சேர்க்கவும்.'),
        style:const TextStyle(fontSize:11,color:muted)),
      const SizedBox(height:10),
      Text(uiText(context, 'Suggested audiences', 'பரிந்துரைக்கப்பட்ட பயனர் குழுக்கள்'),style:const TextStyle(fontSize:12,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Wrap(spacing:8,runSpacing:8,children:[for(final name in audienceSuggestions(d))FilterChip(label:Text(name),selected:d.audiences.contains(name),onSelected:editable?(v)=>v?add(name):c.change((){d.audiences.remove(name);d.audience=d.audiences.join(', ');}):null)]),
      const SizedBox(height:15),
      Row(children:[Expanded(child:TextField(controller:input,enabled:editable,decoration:InputDecoration(labelText:uiText(context, 'Custom audience', 'தனிப்பயன் பயனர் குழு'),hintText:uiText(context, 'e.g. Independent tutors', 'எ.கா. தனிப்பட்ட ஆசிரியர்கள்')),onSubmitted:add)),const SizedBox(width:9),FilledButton.icon(onPressed:editable?()=>add(input.text):null,icon:const Icon(Icons.add,size:18),label:Text(uiText(context, 'Add', 'சேர்')))]),
      const SizedBox(height:13),
      Wrap(spacing:6,runSpacing:6,children:[for(final audience in d.audiences)if(!editable)Chip(label:Text(audience))else EditableChip(label:audience,onRemove:(){if (!editable) return; c.change((){d.audiences.remove(audience);d.audience=d.audiences.join(', ');});},onEdit:()async{
        if (d.approved || c.saving) return;

        final generation = authSession.generation;
        final revision = c.localRevision;
        var audienceText = audience;

        final edited = await showDialog<String>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: Text(uiText(
              dialogContext,
              'Edit audience',
              'பயனர் குழுவைத் திருத்து',
            )),
            content: TextFormField(
              key: const ValueKey('edit-audience-field'),
              initialValue: audience,
              autofocus: true,
              onChanged: (value) => audienceText = value,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: Text(uiText(
                  dialogContext, 'Cancel', 'ரத்து செய்',
                )),
              ),
              FilledButton(
                onPressed: () {
                  final value = audienceText.trim();
                  if (value.isNotEmpty) {
                    Navigator.pop(dialogContext, value);
                  }
                },
                child: Text(uiText(
                  dialogContext, 'Save', 'சேமி',
                )),
              ),
            ],
          ),
        );

        if (!mounted ||
            !context.mounted ||
            edited == null ||
            !identical(widget.controller, c) ||
            !identical(c.draft, d) ||
            c.localRevision != revision ||
            authSession.generation != generation ||
            c.saving ||
            d.approved) {
          return;
        }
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
            SnackBar(content: Text(uiText(context, 'This audience already exists.', 'இந்தப் பயனர் குழு ஏற்கனவே உள்ளது.'))),
          );
          return;
        }
        c.change(() {
          d.audiences[index] = value;
          d.audience = d.audiences.join(', ');
        });
      })]),
      const SizedBox(height:15),
      Wrap(spacing:7,children:[studioTag('${uiText(context, 'Platform', 'தளம்')}: ${d.targets.join(' + ')}'),studioTag('${uiText(context, 'Technology', 'தொழில்நுட்பம்')}: ${d.webStack}'),studioTag('${uiText(context, 'Selected', 'தேர்ந்தெடுக்கப்பட்டவை')}: ${d.audiences.length}')]),
    ]));
  }
}
