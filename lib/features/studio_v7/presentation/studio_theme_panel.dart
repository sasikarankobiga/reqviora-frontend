import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_brand_assets.dart';

class StudioThemePanel extends StatefulWidget {
  const StudioThemePanel({super.key,required this.controller});
  final StudioController controller;
  @override
  State<StudioThemePanel> createState()=>_StudioThemePanelState();
}
class _StudioThemePanelState extends State<StudioThemePanel> {
  bool showAssets = false;
  @override
  Widget build(BuildContext context){
    final c=widget.controller,d=c.draft;
    Widget drop(String name,String current,List<String> options,void Function(String) change)=>
      DropdownButtonFormField<String>(key:ValueKey('$name-$current'),initialValue:options.contains(current)?current:options.first,
        isExpanded:true,decoration:InputDecoration(labelText:name),
        items:[for(final o in options)DropdownMenuItem(value:o,child:Text(o))],
        onChanged:(v){if(v!=null)c.change(()=>change(v));});
    return Column(children:[
      studioCard(child: Wrap(spacing: 10, runSpacing: 8, children: [
        ChoiceChip(label: const Text('Theme & Typography'), selected: !showAssets,
          onSelected: (_) => setState(() => showAssets = false)),
        ChoiceChip(key: const ValueKey('studio-brand-assets-tab'),
          label: const Text('Logo & Assets'), selected: showAssets,
          onSelected: (_) => setState(() => showAssets = true)),
      ])),
      const SizedBox(height: 13),
      if (showAssets) StudioBrandAssets(controller: c) else ...[
      studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading('Project theme only',subtitle:'This palette changes generated project screens, not the REQVIORA header, sidebar or app theme.'),
        const SizedBox(height:13),
        SegmentedButton<bool>(segments:const [ButtonSegment(value:false,label:Text('Light'),icon:Icon(Icons.light_mode_outlined)),ButtonSegment(value:true,label:Text('Dark'),icon:Icon(Icons.dark_mode_outlined))],
          selected:{d.dark},onSelectionChanged:(v)=>c.change(()=>d.dark=v.first)),
        const SizedBox(height:13),
        Wrap(spacing:9,runSpacing:9,children:[for(final item in presetPalettes.entries)
          OutlinedButton(onPressed:()=>c.change((){d.palette=item.key;d.primaryColor=item.value[0];d.accentColor=item.value[1];d.backgroundColor=item.value[2];}),
          child:Row(mainAxisSize:MainAxisSize.min,children:[CircleAvatar(radius:8,backgroundColor:Color(item.value[0])),const SizedBox(width:7),Text(item.key)]))]),
        const SizedBox(height:12),
        Wrap(spacing:9,runSpacing:9,children:[SizedBox(width:178,child:ColorEditor(label:'Primary',value:d.primaryColor,onChanged:(v)=>c.change(()=>d.primaryColor=v))),
          SizedBox(width:178,child:ColorEditor(label:'Accent',value:d.accentColor,onChanged:(v)=>c.change(()=>d.accentColor=v))),
          SizedBox(width:178,child:ColorEditor(label:'Background',value:d.backgroundColor,onChanged:(v)=>c.change(()=>d.backgroundColor=v))),
          SizedBox(width:178,child:ColorEditor(label:'Surface',value:d.surfaceColor??(d.dark?0xFF293249:0xFFFFFFFF),onChanged:(v)=>c.change(()=>d.surfaceColor=v))),
          SizedBox(width:178,child:ColorEditor(label:'Text',value:d.textColor??(d.dark?0xFFFFFFFF:0xFF182039),onChanged:(v)=>c.change(()=>d.textColor=v))),
          SizedBox(width:178,child:ColorEditor(label:'Border',value:d.borderColor,onChanged:(v)=>c.change(()=>d.borderColor=v))),
        ]),
        const SizedBox(height:12),Material(type: MaterialType.transparency, child: SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Gradient background'),value:d.gradientEnabled,onChanged:(v)=>c.change(()=>d.gradientEnabled=v))),
        if(d.gradientEnabled)...[SizedBox(width:180,child:ColorEditor(label:'Gradient end',value:d.gradientEnd,onChanged:(v)=>c.change(()=>d.gradientEnd=v))),Text('Direction: ${d.gradientAngle.round()}°'),Slider(value:d.gradientAngle.clamp(0,360).toDouble(),min:0,max:360,onChanged:(v)=>c.change(()=>d.gradientAngle=v))],
      ])),const SizedBox(height:13),
      studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading('Typography',subtitle:'Uses system fonts or Flutter Roboto. No unlicensed font files are distributed.'),
        const SizedBox(height:12),
        drop('Font family',d.font,['Roboto','Arial','Serif','Monospace'],(v)=>d.font=v),
        const SizedBox(height:10),
        drop('Font weight',d.fontWeight,['Regular','Bold'],(v)=>d.fontWeight=v),
        const SizedBox(height:10),
        drop('Text alignment',d.textAlign,['Left','Center','Right'],(v)=>d.textAlign=v),
        const SizedBox(height:13),
        Text('Heading size · ${d.headingFontSize.round()} px'),
        Slider(value:d.headingFontSize.clamp(14,32).toDouble(),min:14,max:32,divisions:18,onChanged:(v)=>c.change(()=>d.headingFontSize=v)),
        Text('Body size · ${d.bodyFontSize.round()} px'),
        Slider(value:d.bodyFontSize.clamp(10,20).toDouble(),min:10,max:20,divisions:10,onChanged:(v)=>c.change(()=>d.bodyFontSize=v)),
        Text('Line spacing · ${d.lineSpacing.toStringAsFixed(2)}'),
        Slider(value:d.lineSpacing.clamp(1,2).toDouble(),min:1,max:2,divisions:10,onChanged:(v)=>c.change(()=>d.lineSpacing=v)),
        const Divider(height:24),
        drop('Corner treatment',d.surface,['Rounded','Square','Pill'],(v)=>d.surface=v),
        const SizedBox(height:9),drop('Spacing',d.density,['Compact','Comfortable','Spacious'],(v)=>d.density=v),
      ])),
      ],
    ]);
  }
}
