import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_builder_labels.dart';

class StudioThemePanel extends StatefulWidget {
  const StudioThemePanel({super.key,required this.controller});
  final StudioController controller;
  @override
  State<StudioThemePanel> createState()=>_StudioThemePanelState();
}
class _StudioThemePanelState extends State<StudioThemePanel> {
  @override
  Widget build(BuildContext context){
    final c=widget.controller,d=c.draft;
    Widget drop(String name,String current,List<String> options,void Function(String) change)=>
      DropdownButtonFormField<String>(key:ValueKey('$name-$current'),initialValue:options.contains(current)?current:options.first,
        isExpanded:true,decoration:InputDecoration(labelText:name),
        items:[for(final o in options)DropdownMenuItem(value:o,child:Text(switch(o){'Regular'=>uiText(context,o,'சாதாரணம்'),'Bold'=>uiText(context,o,'தடிமன்'),'Left'=>uiText(context,o,'இடது'),'Center'=>uiText(context,o,'மையம்'),'Right'=>uiText(context,o,'வலது'),_=>studioBuilderLabel(context,o)}))],
        onChanged:(v){if(v!=null)c.change(()=>change(v));});
    return AbsorbPointer(absorbing: d.approved || c.saving, child: Column(children:[
      studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading(uiText(context, 'Project theme only', 'திட்டத் தோற்றம் மட்டும்'),subtitle:uiText(context, 'This palette changes generated project screens, not the REQVIORA header, sidebar or app theme.', 'இந்த நிறங்கள் திட்டத் திரைகளை மட்டுமே மாற்றும்; REQVIORA தோற்றத்தை மாற்றாது.')),
        const SizedBox(height:13),
        SegmentedButton<bool>(segments:[ButtonSegment(value:false,label:Text(uiText(context, 'Light', 'ஒளி')),icon:const Icon(Icons.light_mode_outlined)),ButtonSegment(value:true,label:Text(uiText(context, 'Dark', 'இருள்')),icon:const Icon(Icons.dark_mode_outlined))],
          selected:{d.dark},onSelectionChanged:(v)=>c.change(()=>d.dark=v.first)),
        const SizedBox(height:13),
        Wrap(spacing:9,runSpacing:9,children:[for(final item in presetPalettes.entries)
          OutlinedButton(onPressed:()=>c.change((){d.palette=item.key;d.primaryColor=item.value[0];d.accentColor=item.value[1];d.backgroundColor=item.value[2];}),
          child:Row(mainAxisSize:MainAxisSize.min,children:[CircleAvatar(radius:8,backgroundColor:Color(item.value[0])),const SizedBox(width:7),Flexible(child:Text(studioBuilderLabel(context,item.key),softWrap:true))]))]),
        const SizedBox(height:12),
        Wrap(spacing:9,runSpacing:9,children:[SizedBox(width:178,child:ColorEditor(label:uiText(context, 'Primary', 'முதன்மை'),value:d.primaryColor,onChanged:(v)=>c.change(()=>d.primaryColor=v))),
          SizedBox(width:178,child:ColorEditor(label:uiText(context, 'Accent', 'துணை நிறம்'),value:d.accentColor,onChanged:(v)=>c.change(()=>d.accentColor=v))),
          SizedBox(width:178,child:ColorEditor(label:uiText(context, 'Background', 'பின்னணி'),value:d.backgroundColor,onChanged:(v)=>c.change(()=>d.backgroundColor=v))),
          SizedBox(width:178,child:ColorEditor(label:uiText(context, 'Surface', 'மேற்பரப்பு'),value:d.surfaceColor??(d.dark?0xFF293249:0xFFFFFFFF),onChanged:(v)=>c.change(()=>d.surfaceColor=v))),
          SizedBox(width:178,child:ColorEditor(label:uiText(context, 'Text', 'உரை'),value:d.textColor??(d.dark?0xFFFFFFFF:0xFF182039),onChanged:(v)=>c.change(()=>d.textColor=v))),
          SizedBox(width:178,child:ColorEditor(label:uiText(context, 'Border', 'எல்லை'),value:d.borderColor,onChanged:(v)=>c.change(()=>d.borderColor=v))),
        ]),
        const SizedBox(height:12),Material(type: MaterialType.transparency, child: SwitchListTile(contentPadding:EdgeInsets.zero,title:Text(uiText(context, 'Gradient background', 'நிறமாற்றப் பின்னணி')),value:d.gradientEnabled,onChanged:(v)=>c.change(()=>d.gradientEnabled=v))),
        if(d.gradientEnabled)...[SizedBox(width:180,child:ColorEditor(label:uiText(context, 'Gradient end', 'நிறமாற்ற முடிவு'),value:d.gradientEnd,onChanged:(v)=>c.change(()=>d.gradientEnd=v))),Text(uiText(context, 'Direction: ${d.gradientAngle.round()}°', 'திசை: ${d.gradientAngle.round()}°')),Slider(value:d.gradientAngle.clamp(0,360).toDouble(),min:0,max:360,onChanged:(v)=>c.change(()=>d.gradientAngle=v))],
      ])),const SizedBox(height:13),
      studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading(uiText(context, 'Typography', 'எழுத்தமைப்பு'),subtitle:uiText(context, 'Uses system fonts or Flutter Roboto. No unlicensed font files are distributed.', 'கணினி எழுத்துருக்கள் அல்லது Flutter Roboto பயன்படுத்தப்படுகின்றன. உரிமமற்ற எழுத்துருக்கள் விநியோகிக்கப்படுவதில்லை.')),
        const SizedBox(height:12),
        drop(uiText(context, 'Font family', 'எழுத்துரு'),d.font,['Roboto','Arial','Serif','Monospace'],(v)=>d.font=v),
        const SizedBox(height:10),
        drop(uiText(context, 'Font weight', 'எழுத்துத் தடிமன்'),d.fontWeight,['Regular','Bold'],(v)=>d.fontWeight=v),
        const SizedBox(height:10),
        drop(uiText(context, 'Text alignment', 'உரைச் சீரமைப்பு'),d.textAlign,['Left','Center','Right'],(v)=>d.textAlign=v),
        const SizedBox(height:13),
        Text(uiText(context, 'Heading size · ${d.headingFontSize.round()} px', 'தலைப்பு அளவு · ${d.headingFontSize.round()} px')),
        Slider(value:d.headingFontSize.clamp(14,32).toDouble(),min:14,max:32,divisions:18,onChanged:(v)=>c.change(()=>d.headingFontSize=v)),
        Text(uiText(context, 'Body size · ${d.bodyFontSize.round()} px', 'உரை அளவு · ${d.bodyFontSize.round()} px')),
        Slider(value:d.bodyFontSize.clamp(10,20).toDouble(),min:10,max:20,divisions:10,onChanged:(v)=>c.change(()=>d.bodyFontSize=v)),
        Text(uiText(context, 'Line spacing · ${d.lineSpacing.toStringAsFixed(2)}', 'வரி இடைவெளி · ${d.lineSpacing.toStringAsFixed(2)}')),
        Slider(value:d.lineSpacing.clamp(1,2).toDouble(),min:1,max:2,divisions:10,onChanged:(v)=>c.change(()=>d.lineSpacing=v)),
      ])),
    ]));
  }
}
