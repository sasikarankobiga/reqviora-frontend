import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../domain/studio_state.dart';

const violet = Color(0xFF7134DE);
const ink = Color(0xFF17182E);
const muted = Color(0xFF74768C);
const border = Color(0xFFE5E3F1);
const canvas = Color(0xFFF9F8FF);

Widget studioCard({required Widget child, EdgeInsetsGeometry? padding, Color? color, double radius = 14}) => Container(
  padding: padding ?? const EdgeInsets.all(20),
  decoration: BoxDecoration(color: color ?? Colors.white, borderRadius: BorderRadius.circular(radius), border: Border.all(color: border)),
  child: child,
);

Widget heading(String title, {String? subtitle, Widget? trailing}) =>
    LayoutBuilder(builder: (context, constraints) {
      final description = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 20,
            color: ink,
          )),
          if (subtitle != null) ...[
            const SizedBox(height: 5),
            Text(subtitle, style: const TextStyle(
              color: muted, fontSize: 13,
            )),
          ],
        ],
      );

      if (trailing == null) return description;

      if (constraints.maxWidth < 440) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            description,
            const SizedBox(height: 8),
            trailing,
          ],
        );
      }

      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: description),
          const SizedBox(width: 8),
          trailing,
        ],
      );
    });

Widget studioTag(String label, {Color? tint, IconData? icon}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(color: (tint ?? violet).withValues(alpha: .09), borderRadius: BorderRadius.circular(8)),
  child: Row(mainAxisSize: MainAxisSize.min, children: [
    if (icon != null) ...[Icon(icon, color: tint ?? violet, size: 14), const SizedBox(width: 5)],
    Flexible(child: Text(
      label,
      softWrap: true,
      style: TextStyle(
        fontSize: 11,
        color: tint ?? violet,
        fontWeight: FontWeight.w700,
      ),
    )),
  ]),
);

Widget sectionSpace() => const SizedBox(height: 20);

Future<String?> editText(BuildContext context, {required String title, String initial = '', String hint = '', int lines = 1}) async {
  final controller = TextEditingController(text: initial);
  final result = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
    title: Text(title),
    content: SizedBox(width: 430, child: TextField(controller: controller, autofocus: true, maxLines: lines, decoration: InputDecoration(hintText: hint))),
    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
      FilledButton(onPressed: () {if (controller.text.trim().isNotEmpty) Navigator.pop(ctx, controller.text.trim());}, child: const Text('Save'))],
  ));
  controller.dispose();
  return result;
}

Future<bool> confirmAction(BuildContext context, String title, String message) async => await showDialog<bool>(
  context: context, builder: (ctx) => AlertDialog(title: Text(title), content: Text(message), actions: [
    TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
    FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Confirm')),
  ]),
) ?? false;

class PreviewPhone extends StatelessWidget {
  const PreviewPhone({super.key, required this.draft, this.screen, this.wide = false, this.onElementTap, this.selectedElement, this.device,this.state,this.onNavigate,this.hiddenElements=const <String>{},this.disabledElements=const <String>{},this.elementKeys=const <String,GlobalKey>{}});
  final StudioDraft draft;
  final StudioScreen? screen;
  final bool wide;
  final String? device;
  final void Function(String)? onElementTap;
  final void Function(String)? onNavigate;
  final String? selectedElement;
  final String? state;
  final Set<String> hiddenElements,disabledElements;
  final Map<String,GlobalKey> elementKeys;
  String get visibleState=>state??draft.previewState;
  @override
  Widget build(BuildContext context) {
    final primary = Color(draft.primaryColor);
    final bg = draft.dark && draft.backgroundColor==0xFFF7F5FF ? const Color(0xFF151C30) : Color(draft.backgroundColor);
    final fg = Color(draft.textColor??(draft.dark?0xFFFFFFFF:0xFF182039));
    final current = screen ?? (draft.screens.isEmpty ? StudioScreen(id: 'placeholder', name: draft.name) : draft.screens.first);
    final elements = current.generated ? current.elements : _previewElements(current);
    final compact = !wide;
    final placement = draft.navigationPlacement == 'Auto' ? (wide ? 'None' : 'Legacy') : draft.navigationPlacement;
    Widget navigation({bool vertical = false}) {
      final items = draft.screens.take(4).toList();
      if (items.isEmpty) return const SizedBox.shrink();
      Widget entry(StudioScreen item) => InkWell(
        onTap: onNavigate == null ? null : () => onNavigate!(item.id),
        child: Padding(padding: const EdgeInsets.all(6), child: Text(item.name, maxLines: 1,
          overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10, color: item.id == current.id ? primary : fg))),
      );
      return Container(key: ValueKey('project-navigation-$placement'), color: Color(draft.surfaceColor ?? (draft.dark ? 0xFF1F2842 : 0xFFFFFFFF)),
        child: vertical ? SizedBox(width: compact ? 68 : 98, child: SingleChildScrollView(child: Column(children: [for (final item in items) entry(item)])))
          : Row(children: [for (final item in items) Expanded(child: entry(item))]));
    }
    final renderDevice = device ?? draft.target;
    final family = switch(draft.font){
      'Serif' => 'Georgia', 'Monospace' => 'Courier New',
      'Arial' => 'Arial', _ => 'Roboto',
    };
    return MediaQuery(
      data:MediaQuery.of(context).copyWith(textScaler:TextScaler.linear((draft.bodyFontSize/12).clamp(.8,1.7).toDouble())),
      child:DefaultTextStyle.merge(
      style: TextStyle(fontFamily:family,height:draft.lineSpacing),
      child:Container(
      width: wide ? (renderDevice == 'Tablet' ? 420 : renderDevice == 'Desktop' ? 560 : 488) : 258,
      height: wide ? (renderDevice == 'Tablet' ? 560 : renderDevice=='Desktop'?330:285) : 515,
      decoration: BoxDecoration(color: const Color(0xFF161A2C), borderRadius: BorderRadius.circular(wide ? 20 : 34), boxShadow: const [BoxShadow(color: Color(0x1E1A2342), blurRadius: 22, offset: Offset(0, 12))]),
      padding: EdgeInsets.all(wide ? 6 : 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(wide ? 15 : 27),
        child: Container(
          decoration:BoxDecoration(color:bg,gradient:draft.gradientEnabled?LinearGradient(colors:[bg,Color(draft.gradientEnd)],transform:GradientRotation(draft.gradientAngle*math.pi/180)):null),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            if (!wide) Padding(padding: const EdgeInsets.fromLTRB(18, 10, 18, 8), child: Row(children: [Text('9:41', style: TextStyle(fontSize: 9, color: fg, fontWeight: FontWeight.w800)), const Spacer(), Icon(Icons.wifi_rounded, color: fg, size: 12), const SizedBox(width: 4), Icon(Icons.battery_full_rounded, color: fg, size: 12)])),
            Container(padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15), color: Color(draft.surfaceColor??(draft.dark?0xFF1F2842:0xFFFFFFFF)),
              child: Row(children: [logoPreview(draft,size:24),const SizedBox(width: 8), Expanded(child: Text(draft.name, maxLines:1,overflow:TextOverflow.ellipsis, style:TextStyle(color:fg,fontSize:compact?11:13,fontWeight:FontWeight.w800))), Icon(Icons.menu_rounded,color:fg,size:17)])),
            if (placement == 'Top') navigation(),
            Expanded(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              if (placement == 'Sidebar') navigation(vertical: true),
              Expanded(child: SingleChildScrollView(padding: const EdgeInsets.all(15), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(current.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: draft.textAlign == 'Center' ? TextAlign.center : draft.textAlign == 'Right' ? TextAlign.right : TextAlign.left, style: TextStyle(fontSize:draft.headingFontSize*(compact ? 0.83 : 1.0), fontWeight:draft.fontWeight=='Bold'?FontWeight.w900:FontWeight.w700, color: fg)),
              const SizedBox(height: 4), Text(draft.audiences.isEmpty ? (draft.audience.isEmpty ? 'Project preview' : draft.audience) : draft.audiences.join(' · '),maxLines:2,overflow:TextOverflow.ellipsis, style: TextStyle(color: fg.withValues(alpha: .6), fontSize: 10)),
              const SizedBox(height: 13),
              if(visibleState!='Default') _stateNotice(visibleState,primary,fg),
              if(visibleState!='Empty') Opacity(
                opacity:visibleState == 'Disabled' ? 0.35 : 1.0,
                child:Column(children:[...elements.where((e)=>current.properties[e]?['hidden']!=true&&!hiddenElements.contains(e)).take(wide?10:24).map((e)=>KeyedSubtree(key:elementKeys[e],child:_element(e,current,primary,fg,compact)))])),
            ]))),
            ])),
            if (placement == 'Bottom') navigation(),
            if (placement == 'Legacy') Container(padding: const EdgeInsets.symmetric(vertical: 11), color: Color(draft.surfaceColor??(draft.dark?0xFF1F2842:0xFFFFFFFF)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [Icon(Icons.home_filled,size:18,color:primary),Icon(Icons.search,size:18,color:fg.withValues(alpha:.5)),Icon(Icons.favorite_border,size:18,color:fg.withValues(alpha:.5)),Icon(Icons.person_outline,size:18,color:fg.withValues(alpha:.5))])),
          ]),
        ),
      ),
    )));
  }

  List<String> _previewElements(StudioScreen current) {
    if(current.features.isEmpty) return <String>['Header'];
    final labels='${current.name} ${current.features.join(' ')}'.toLowerCase();
    final parts=<String>['Header'];
    if(labels.contains('search')||labels.contains('filter'))parts.add('Search');
    if(labels.contains('name')||labels.contains('password')||labels.contains('form')||labels.contains('email'))parts.add('Input');
    if(labels.contains('image')||labels.contains('photo')||labels.contains('product')||labels.contains('gallery'))parts.add('Image');
    if(labels.contains('chart')||labels.contains('report')||labels.contains('statistic'))parts.add('Chart');
    if(labels.contains('tab')||labels.contains('navigation'))parts.add('Tabs');
    if(labels.contains('card')||labels.contains('details')||labels.contains('list')||labels.contains('result'))parts.add('Card');
    if(labels.contains('action')||labels.contains('submit')||labels.contains('confirm')||labels.contains('book')||labels.contains('button'))parts.add('Button');
    if(parts.length==1)parts.add('Card');
    return parts;
  }

  Widget _stateNotice(String value,Color primary,Color fg){
    final icon=switch(value){'Loading'=>Icons.hourglass_top,'Success'=>Icons.check_circle_outline,
      'Error'=>Icons.error_outline,'Empty'=>Icons.inbox_outlined,_=>Icons.block};
    final label=switch(value){'Loading'=>'Loading content…','Success'=>'Action completed',
      'Error'=>'Could not load this screen','Empty'=>'No results available',_=>'Controls unavailable'};
    return Padding(padding:const EdgeInsets.only(bottom:10),child:Container(
      width:double.infinity,padding:const EdgeInsets.all(11),
      decoration:BoxDecoration(color:primary.withValues(alpha:.12),borderRadius:BorderRadius.circular(9)),
      child:Row(children:[Icon(icon,color:primary,size:16),const SizedBox(width:7),Expanded(child:Text(label,style:TextStyle(color:fg,fontSize:10)))])));
  }

  Widget _assetImage(StudioDraft draft,Map<String,dynamic> properties,Color primary,double radius){
    if(draft.assets.isEmpty)return Icon(Icons.image_outlined,color:primary,size:26);
    try{
      final index=((properties['assetIndex'] as num?)?.toInt()??0).clamp(0,draft.assets.length-1).toInt();
      final raw=base64Decode(draft.assets[index]['data']!.split('base64,').last);
      return ClipRRect(borderRadius:BorderRadius.circular(radius),child:Image.memory(Uint8List.fromList(raw),
        height:74,width:double.infinity,fit:BoxFit.cover));
    } catch (_){return Icon(Icons.broken_image_outlined,color:primary,size:26);}
  }

  Widget _element(String name, StudioScreen current, Color primary, Color fg, bool compact) {
    final properties = current.properties[name] ?? <String,dynamic>{};
    final declaredKind = (properties['kind'] ?? '').toString().toLowerCase();
    final lowercase = declaredKind.isEmpty ? name.toLowerCase() : declaredKind;
    final type = lowercase.contains('search') ? 'search' : lowercase.contains('button') ? 'button' :
      lowercase.contains('card') ? 'card' : lowercase.contains('image') ? 'image' :
      lowercase.contains('form') || lowercase.contains('input') || lowercase.contains('password') ? 'input' :
      lowercase.contains('tab') || lowercase.contains('navigation') ? 'tabs' :
      lowercase.contains('chart') ? 'chart' : lowercase.contains('avatar') ? 'avatar' :
      lowercase.contains('toggle') ? 'toggle' : lowercase.contains('checkbox') ? 'checkbox' :
      lowercase.contains('dropdown') ? 'dropdown' : lowercase.contains('table') ? 'table' :
      lowercase.contains('chip') ? 'chip' : lowercase.contains('modal') ? 'modal' :
      lowercase.contains('toast') ? 'toast' : lowercase.contains('header') ? 'header' : lowercase;
    final nameKey = type.isEmpty ? type : type[0].toUpperCase() + type.substring(1);
    final variant = (properties['style'] as String?) ?? draft.overrides[name] ?? draft.overrides[nameKey] ?? draft.componentPack;
    final displayText = (properties['label'] ?? name).toString();
    final isSharp = variant == 'Neo Brutal' || variant == 'Outline' || draft.surface == 'Square';
    final radius = isSharp ? 3.0 : variant == 'Soft' ? 22.0 : 10.0;
    final bg = Color(draft.surfaceColor??(draft.dark?0xFF293249:0xFFFFFFFF));
    final compactPadding = draft.density == 'Compact' ? 8.0 : draft.density == 'Spacious' ? 15.0 : 11.0;
    final buttonFill = variant == 'Outline' ? Colors.transparent :
      variant == 'Glass' ? primary.withValues(alpha:.18) :
      variant == 'Pastel' ? Color(draft.accentColor).withValues(alpha:.32) :
      variant == 'Midnight' ? Color.lerp(primary,Colors.black,.18)! : primary;
    final buttonText = const ['Outline','Glass','Pastel'].contains(variant) ? primary : Colors.white;
    final content = switch (type) {
      'header' => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(displayText == 'Header' ? 'Welcome back' : displayText, style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800))),
      'search' => Container(margin: const EdgeInsets.only(bottom: 9), padding: EdgeInsets.all(compactPadding), decoration: BoxDecoration(color: bg,borderRadius:BorderRadius.circular(radius),border:Border.all(color:Color(draft.borderColor))),child: Row(children: [Icon(Icons.search,color:fg,size:15),const SizedBox(width:8),Expanded(child:Text(displayText == 'Search' || displayText == 'Search bar' ? 'Search anything...' : displayText,overflow:TextOverflow.ellipsis,style:TextStyle(color:fg,fontSize:10)))])),
      'button' => Container(margin: const EdgeInsets.only(bottom:9), padding: EdgeInsets.symmetric(vertical:compactPadding+1), alignment: Alignment.center, decoration: BoxDecoration(color:buttonFill, gradient:variant=='Gradient'?LinearGradient(colors:[primary,Color(draft.accentColor)]):null, borderRadius: BorderRadius.circular(radius),border:variant=='Outline'||variant=='Neo Brutal'?Border.all(color:primary,width:variant=='Neo Brutal'?2:1.5):null, boxShadow: variant=='Neo Brutal' ? [BoxShadow(color:primary.withValues(alpha:.65),offset:const Offset(3,3))] : null),child: Text(displayText == 'Button' ? 'Continue' : displayText,style:TextStyle(color:buttonText,fontWeight:FontWeight.w800,fontSize:11))),
      'card' => Container(margin: const EdgeInsets.only(bottom:9), padding: EdgeInsets.all(compactPadding), decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(radius),border:Border.all(color:primary.withValues(alpha:.14))),child:Row(children:[Container(height:36,width:36,decoration:BoxDecoration(color:primary.withValues(alpha:.15),borderRadius:BorderRadius.circular(8)),child:Icon(switch(draft.iconPreset){'Heart'=>Icons.favorite_outline,'Book'=>Icons.menu_book_outlined,'Check'=>Icons.check_circle_outline,'Bolt'=>Icons.bolt_outlined,_=>Icons.auto_awesome},color:primary,size:19)),const SizedBox(width:10),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(displayText == 'Card'?(current.features.isEmpty?'Featured content':current.features.first):displayText,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:fg,fontSize:11,fontWeight:FontWeight.w800)),const SizedBox(height:3),const Text('Details and information',style:TextStyle(color:muted,fontSize:9))]))])),
      'input' => Container(margin:const EdgeInsets.only(bottom:9),padding:EdgeInsets.all(compactPadding),decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(radius),border:Border.all(color:Color(draft.borderColor))),child:Text(displayText.contains('Input') || displayText.contains('input') ? 'Type your information...' : displayText,style:const TextStyle(color:muted,fontSize:10))),
      'tabs' => Padding(padding:const EdgeInsets.only(bottom:10),child:Row(children:[studioTag('Overview',tint:primary),const SizedBox(width:6),const Text('Activity    Settings',style:TextStyle(color:muted,fontSize:10))])),
      'image' => Container(margin:const EdgeInsets.only(bottom:9),height:74,
        decoration:BoxDecoration(color:primary.withValues(alpha:.11),borderRadius:BorderRadius.circular(radius)),
        child:Center(child:_assetImage(draft,properties,primary,radius))),
      'avatar' => Padding(padding:const EdgeInsets.only(bottom:9),child:CircleAvatar(backgroundColor:primary.withValues(alpha:.15),child:Icon(Icons.person,color:primary))),
      'checkbox' => Padding(padding:const EdgeInsets.only(bottom:9),child:Row(children:[Icon(Icons.check_box_outlined,color:primary,size:17),const SizedBox(width:6),Text('Remember choice',style:TextStyle(color:fg,fontSize:10))])),
      'toggle' => Padding(padding:const EdgeInsets.only(bottom:9),child:Row(children:[Text('Notifications',style:TextStyle(color:fg,fontSize:10)),const Spacer(),Icon(Icons.toggle_on,color:primary,size:28)])),
      'dropdown' => Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(9),decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(radius),border:Border.all(color:Color(draft.borderColor))),child:Row(children:[Text('Select an option',style:TextStyle(color:fg,fontSize:10)),const Spacer(),Icon(Icons.keyboard_arrow_down,color:fg,size:18)])),
      'chip' => Padding(padding:const EdgeInsets.only(bottom:9),child:Align(alignment:Alignment.centerLeft,child:studioTag('Selected category',tint:primary))),
      'table' => Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(8),decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(radius)),child:Column(children:[for(final v in ['Name          Status','Record 01     Active','Record 02     Pending'])Padding(padding:const EdgeInsets.symmetric(vertical:3),child:Text(v,style:TextStyle(fontSize:10,color:fg)))])),
      'modal' => Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(radius),border:Border.all(color:primary.withValues(alpha:.25))),child:Text('Dialog preview · Confirm action',style:TextStyle(color:fg,fontSize:10))),
      'toast' => Container(margin:const EdgeInsets.only(bottom:9),padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:primary.withValues(alpha:.12),borderRadius:BorderRadius.circular(radius)),child:Text('✓  Changes saved',style:TextStyle(color:fg,fontSize:10))),
      'chart' => Container(margin: const EdgeInsets.only(bottom:9), height:58,decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(radius)),child:Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,crossAxisAlignment:CrossAxisAlignment.end,children:[for (final h in <double>[18.0, 32.0, 22.0, 42.0, 30.0]) Container(width:13,height:h,decoration:BoxDecoration(color:primary.withValues(alpha:h/50),borderRadius:BorderRadius.circular(3)))])),
      _ => Padding(padding:const EdgeInsets.only(bottom:10),child:Row(children:[Icon(Icons.check_circle_outline,color:primary,size:16),const SizedBox(width:8),Expanded(child:Text(name,maxLines:1,overflow:TextOverflow.ellipsis,style:TextStyle(color:fg,fontSize:10)))])),
    };
    final width = ((properties['width'] as num?)?.toDouble() ?? 100).clamp(40, 100).toDouble();
    final align = (properties['alignment'] ?? 'left').toString();
    final alignment = align == 'right' ? Alignment.centerRight : align == 'center' ? Alignment.center : Alignment.centerLeft;
    final opacity = ((properties['opacity'] as num?)?.toDouble() ?? 100).clamp(25,100).toDouble() / 100;
    final gap = ((properties['spacing'] as num?)?.toDouble() ?? 0).clamp(0, 24).toDouble();
    final body = FractionallySizedBox(widthFactor: width / 100, alignment: alignment,
      child: Opacity(opacity:opacity, child:Padding(padding:EdgeInsets.only(top:gap),child:content)));
    final framed = selectedElement == name ? Container(
      decoration:BoxDecoration(border:Border.all(color:primary,width:2),borderRadius:BorderRadius.circular(6)),
      child:body) : body;
    if(disabledElements.contains(name))return Opacity(opacity:.4,child:framed);
    return onElementTap == null || visibleState=='Disabled' ? framed : InkWell(onTap: () => onElementTap!(name), child: framed);
  }
}

class PackCard extends StatelessWidget {
  const PackCard({super.key, required this.name, required this.selected, required this.onTap, this.compact = false, this.previewColor});
  final Color? previewColor;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final color = previewColor ?? violet;
    final boxRadius = name == 'Neo Brutal' || name == 'Outline' ? 4.0 : name == 'Soft' || name == 'Glass' ? 18.0 : 10.0;
    return InkWell(
      onTap: onTap, borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white,border:Border.all(color:selected? violet:border,width:selected?2:1),borderRadius:BorderRadius.circular(16)),
        child: Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Row(children:[Expanded(child:Text(name,style:const TextStyle(color:ink,fontWeight:FontWeight.w800,fontSize:13))),if(selected)const Icon(Icons.check_circle,color:violet,size:18)]),
          const SizedBox(height: 14),
          Container(height:compact?25:32,decoration:BoxDecoration(color:color,borderRadius:BorderRadius.circular(boxRadius)),alignment:Alignment.center,child:const Text('Get started',style:TextStyle(color:Colors.white,fontSize:10,fontWeight:FontWeight.w700))),
          const SizedBox(height:8),
          Container(padding: const EdgeInsets.symmetric(horizontal:9,vertical:8),decoration:BoxDecoration(color:const Color(0xFFF9FAFC),border:Border.all(color:border),borderRadius:BorderRadius.circular(boxRadius)),child:const Row(children:[Icon(Icons.search,color:muted,size:12),SizedBox(width:5),Text('Search',style:TextStyle(color:muted,fontSize:9))])),
          const SizedBox(height:8),
          Container(padding:const EdgeInsets.all(10),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:color.withValues(alpha:.2)),borderRadius:BorderRadius.circular(boxRadius)),child:Row(children:[CircleAvatar(radius:9,backgroundColor:color.withValues(alpha:.15)),const SizedBox(width:6),const Expanded(child:Text('Content card',style:TextStyle(fontSize:9,color:ink)))])),
        ]),
      ),
    );
  }
}

class EditableChip extends StatelessWidget {
  const EditableChip({super.key, required this.label, required this.onRemove, this.onEdit});
  final String label;
  final VoidCallback onRemove;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(10),border:Border.all(color:border)),
    child:Row(mainAxisSize:MainAxisSize.min,children:[
      if(onEdit != null) IconButton(onPressed:onEdit,icon:const Icon(Icons.edit_outlined,size:14,color:muted),tooltip:'Rename'),
      Flexible(child: Padding(
        padding: EdgeInsets.only(left: onEdit == null ? 12 : 0),
        child: Text(
          label,
          softWrap: true,
          style: const TextStyle(fontSize: 12,fontWeight: FontWeight.w600),
        ),
      )),
      IconButton(onPressed:onRemove,icon:const Icon(Icons.close_rounded,size:15,color:muted),tooltip:'Remove'),
    ]),
  );
}

class ColorEditor extends StatelessWidget {
  const ColorEditor({super.key, required this.label, required this.value, required this.onChanged});
  final String label;
  final int value;
  final void Function(int) onChanged;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius:BorderRadius.circular(12),
    onTap:() async {
      int color = value;
      final result = await showDialog<int>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setDialogState){
        final red=(color >> 16)&255,green=(color >> 8)&255,blue=color&255;
        return AlertDialog(title:Text('Customize $label'),content:SizedBox(width:360,child:Column(mainAxisSize:MainAxisSize.min,children:[
          Container(height:52,decoration:BoxDecoration(color:Color(color),borderRadius:BorderRadius.circular(10))),
          for(final item in <(String,int,int)>[('Red',red,16),('Green',green,8),('Blue',blue,0)])
            Row(children:[SizedBox(width:52,child:Text(item.$1)),Expanded(child:Slider(value:item.$2.toDouble(),min:0,max:255,onChanged:(v)=>setDialogState(()=>color=(color & ~(255 << item.$3)) | (v.toInt()<<item.$3)|0xFF000000))),Text('${item.$2}')]),
        ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,color),child:const Text('Apply'))]);
      }));
      if (result != null && context.mounted) {
        onChanged(result);
      }
    },
    child: Container(padding:const EdgeInsets.all(11),decoration:BoxDecoration(color:Colors.white,border:Border.all(color:border),borderRadius:BorderRadius.circular(12)),child:Row(children:[Container(width:29,height:29,decoration:BoxDecoration(color:Color(value),borderRadius:BorderRadius.circular(8))),const SizedBox(width:9),Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(label,style:const TextStyle(fontSize:11,color:muted)),Text('#${(value & 0xFFFFFF).toRadixString(16).padLeft(6,'0').toUpperCase()}',style:const TextStyle(fontSize:12,fontWeight:FontWeight.w700))])),const Icon(Icons.tune,size:17,color:muted)])),
  );
}

Widget logoPreview(StudioDraft d, {double size=44}) {
  final value=d.logoData;
  if(value != null && value.startsWith('data:image/') && value.contains('base64,')){
    try{final image=base64Decode(value.split('base64,').last);return ClipRRect(borderRadius:BorderRadius.circular(12),child:Image.memory(Uint8List.fromList(image),width:size,height:size,fit:BoxFit.contain));}catch(_){/* invalid bytes */}
  }
  final icon = switch(d.logoPreset){'Spark'=>Icons.auto_awesome,'Globe'=>Icons.public,'Network'=>Icons.hub,_=>Icons.layers_rounded};
  return Container(width:size,height:size,decoration:BoxDecoration(color:Color(d.primaryColor),borderRadius:BorderRadius.circular(12)),child:Icon(icon,color:Colors.white,size:size*.55));
}
