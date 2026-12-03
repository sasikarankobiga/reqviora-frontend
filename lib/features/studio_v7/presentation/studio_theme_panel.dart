import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../data/logo_picker.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';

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
        items:[for(final o in options)DropdownMenuItem(value:o,child:Text(o))],
        onChanged:(v){if(v!=null)c.change(()=>change(v));});
    return Column(children:[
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
        const SizedBox(height:12),SwitchListTile(contentPadding:EdgeInsets.zero,title:const Text('Gradient background'),value:d.gradientEnabled,onChanged:(v)=>c.change(()=>d.gradientEnabled=v)),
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
      ])),const SizedBox(height:13),
      studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading('Logo & Assets',subtitle:'Upload PNG, JPG or WEBP up to 500 KB with the existing safe asset picker.'),
        const SizedBox(height:11),Wrap(spacing:9,runSpacing:9,children:[for(final name in ['Layers','Spark','Globe','Network'])ChoiceChip(label:Text(name),selected:d.logoData==null&&d.logoPreset==name,onSelected:(_)=>c.change((){d.logoPreset=name;d.logoData=null;}))]),
        const SizedBox(height:11),Row(children:[logoPreview(d,size:52),const SizedBox(width:13),
          OutlinedButton.icon(onPressed:()async{try{final data=await pickStudioLogo();if(data!=null)c.change(()=>d.logoData=data);}catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}},icon:const Icon(Icons.upload_file),label:const Text('Upload / replace')),
          if(d.logoData!=null)TextButton(onPressed:()=>c.change(()=>d.logoData=null),child:const Text('Remove'))]),
        const SizedBox(height:13),const Text('Illustration / icon style',style:TextStyle(fontSize:12,fontWeight:FontWeight.w700)),
        Wrap(spacing:6,runSpacing:6,children:[for(final icon in ['Spark','Heart','Book','Check','Bolt'])ChoiceChip(
          label:Text(icon),selected:d.iconPreset==icon,onSelected:(_)=>c.change(()=>d.iconPreset=icon))]),
        const Divider(height:24),
        Row(children:[const Expanded(child:Text('Project image library',style:TextStyle(fontSize:13,fontWeight:FontWeight.w800))),
          OutlinedButton.icon(onPressed:d.assets.length>=8?null:()async{
            try{final data=await pickStudioLogo();if(data==null||!context.mounted)return;
              final title=await editText(context,title:'Name asset',initial:'Image ${d.assets.length+1}');
              if(title!=null)c.change(()=>d.assets.add({'name':title,'data':data}));
            }catch(e){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('$e')));}
          },icon:const Icon(Icons.add_photo_alternate_outlined),label:const Text('Add image'))]),
        const SizedBox(height:9),
        Wrap(spacing:10,runSpacing:10,children:[for(final asset in List<Map<String,String>>.of(d.assets))
          SizedBox(width:135,child:Column(children:[
            ClipRRect(borderRadius:BorderRadius.circular(8),child:Image.memory(Uint8List.fromList(base64Decode(asset['data']!.split('base64,').last)),width:125,height:75,fit:BoxFit.cover)),
            Row(children:[Expanded(child:Text(asset['name']??'Image',maxLines:1,overflow:TextOverflow.ellipsis,style:const TextStyle(fontSize:10))),
              IconButton(tooltip:'Replace image',icon:const Icon(Icons.swap_horiz,size:17),onPressed:()async{
                final replacement=await pickStudioLogo();
                if(replacement!=null)c.change(()=>asset['data']=replacement);
              }),
              IconButton(icon:const Icon(Icons.delete_outline,size:17),onPressed:()=>c.change(()=>d.assets.remove(asset)))]),
          ]))]),
        if(d.assets.isEmpty)const Text('No images uploaded yet. Uploads are saved per project.',style:TextStyle(color:muted,fontSize:11)),
      ])),
    ]);
  }
}
