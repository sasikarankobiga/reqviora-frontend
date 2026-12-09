part of 'studio_design.dart';

extension _StudioDesignPanels on _StudioDesignWorkspaceState {
  void _moveLayer(StudioScreen screen, int from, int to) {
    final controller = widget.controller;
    if (controller.draft.approved ||
        controller.saving ||
        !controller.draft.screens.contains(screen) ||
        from < 0 || from >= screen.elements.length ||
        to < 0 || to >= screen.elements.length ||
        from == to) {
      return;
    }
    final element = screen.elements[from];
    if (screen.properties[element]?['locked'] == true) return;
    edit(() {
      screen.elements.removeAt(from);
      screen.elements.insert(to, element);
    });
  }

  Widget _layers(StudioController c) {
    final screen = active;
    return studioCard(padding:const EdgeInsets.all(12),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[const Icon(Icons.layers_outlined,color:violet,size:18),const SizedBox(width:8),Expanded(child:Text(uiText(context, 'Layers', 'அடுக்குகள்'),style:const TextStyle(color:ink,fontWeight:FontWeight.w800,fontSize:13))),
        IconButton(tooltip:uiText(context,'Add component','கூறைச் சேர்'),onPressed:screen==null || c.draft.approved || c.saving ? null : ()=>addElement(screen),icon:const Icon(Icons.add_rounded,size:19))]),
      const Divider(height:12,color:border),
      if(screen==null)Text(uiText(context, 'Select a screen first.', 'முதலில் ஒரு திரையைத் தேர்ந்தெடுக்கவும்.')),style:const TextStyle(color:muted,fontSize:12)) else ...[
        DropdownButtonFormField<String>(isExpanded:true,initialValue:screen.id,
          decoration:InputDecoration(labelText:uiText(context,'Screen','திரை')),items:[for(final item in c.draft.screens)DropdownMenuItem(value:item.id,child:Text(item.name,overflow:TextOverflow.ellipsis))],
          onChanged:(v)=>_refresh((){selected=c.draft.screens.indexWhere((s)=>s.id==v);selectedElement=null;})),
        const SizedBox(height:13),
        Text(uiText(context, '${screen.elements.length} ELEMENTS · DRAG TO REORDER', '${screen.elements.length} கூறுகள் · வரிசை மாற்ற இழுக்கவும்')),style:const TextStyle(color:muted,fontSize:10,letterSpacing:.7,fontWeight:FontWeight.w700)),
        const SizedBox(height:7),
        ReorderableListView.builder(buildDefaultDragHandles:false,shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),itemCount:screen.elements.length,
          onReorderItem:(oldIndex,newIndex) => _moveLayer(screen, oldIndex, newIndex),
          itemBuilder:(context,index){
            final name=screen.elements[index];
            final props=screen.properties[name] ?? <String,dynamic>{};
            final locked=props['locked']==true;
            final hidden=props['hidden']==true;
            return Container(key:ValueKey('layer-${screen.id}-$name'),margin:const EdgeInsets.only(bottom:5),
              decoration:BoxDecoration(color:selectedElement==name?const Color(0xFFF2F0FD):Colors.white,
                borderRadius:BorderRadius.circular(9),border:Border.all(color:selectedElement==name?violet:border)),
              child:Row(children:[
                ReorderableDragStartListener(enabled:!locked && !c.draft.approved && !c.saving,index:index,child:Padding(padding:const EdgeInsets.all(7),child:Icon(Icons.drag_indicator_rounded,size:17,color:locked?border:muted))),
                Expanded(child:InkWell(onTap:(){_refresh(()=>selectedElement=name);openComponentEditor();},child:Padding(padding:const EdgeInsets.symmetric(vertical:12),child:Text(name,maxLines:1,overflow:TextOverflow.ellipsis,
                  style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:hidden?muted:ink))))),
                IconButton(iconSize:16,tooltip:hidden?uiText(context,'Show','காட்டு'):uiText(context,'Hide','மறை'),onPressed:c.draft.approved || c.saving ? null : ()=>edit(()=>propertiesOf(screen,name)['hidden']=!hidden),icon:Icon(hidden?Icons.visibility_off_outlined:Icons.visibility_outlined,color:muted)),
                IconButton(iconSize:16,tooltip:locked?uiText(context,'Unlock','பூட்டை நீக்கு'):uiText(context,'Lock','பூட்டு'),onPressed:c.draft.approved || c.saving ? null : ()=>edit(()=>propertiesOf(screen,name)['locked']=!locked),icon:Icon(locked?Icons.lock_outline:Icons.lock_open_outlined,color:muted)),
              ]));
          }),
        const SizedBox(height:7),OutlinedButton.icon(onPressed:c.draft.approved || c.saving ? null : ()=>addElement(screen),icon:const Icon(Icons.add,size:17),label:Text(uiText(context,'Add component','கூறைச் சேர்'))),
      ],
    ]));
  }

  Widget _inspector(StudioController c){
    final screen=active;
    if(screen==null)return studioCard(child:Text(uiText(context, 'Choose a screen first.', 'முதலில் ஒரு திரையைத் தேர்ந்தெடுக்கவும்.'))));
    final name=selectedElement;
    if(name==null || !screen.elements.contains(name)) {
      return studioCard(padding:const EdgeInsets.all(16),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        heading(uiText(context,'Properties','பண்புகள்'),subtitle:uiText(context,'Select a layer or tap a component on the canvas.','ஒரு அடுக்கைத் தேர்ந்தெடுக்கவும் அல்லது வடிவமைப்பில் ஒரு கூறைத் தொடவும்.')),
        const SizedBox(height:12),studioTag('${screen.name} · ${screen.elements.length} layers'),
        const SizedBox(height:15),Text(uiText(context, 'Select an element to change style, layout, visibility or click behavior.', 'பாணி, அமைப்பு, தெரிவுநிலை அல்லது தொடுதல் செயலை மாற்ற ஒரு கூறைத் தேர்ந்தெடுக்கவும்.')),style:const TextStyle(fontSize:12,color:muted,height:1.5)),
        const SizedBox(height:16),OutlinedButton.icon(onPressed:c.draft.approved || c.saving ? null : ()=>addElement(screen),icon:const Icon(Icons.add,size:17),label:Text(uiText(context,'Add component','கூறைச் சேர்'))),
      ]));
    }
    final properties=screen.properties[name] ?? <String,dynamic>{};
    final locked=properties['locked']==true || c.draft.approved || c.saving;
    final layerIndex = screen.elements.indexOf(name);
    final rawAlign = properties['alignment']?.toString();
    final align = const ['left', 'center', 'right'].contains(rawAlign)
        ? rawAlign!
        : 'left';

    double safeNumber(String key, double fallback, double min, double max) {
      final raw = properties[key];
      final value = raw is num
          ? raw.toDouble()
          : double.tryParse(raw?.toString() ?? '');
      return (value != null && value.isFinite ? value : fallback)
          .clamp(min, max)
          .toDouble();
    }

    final width = safeNumber('width', 100, 40, 100);
    final opacity = safeNumber('opacity', 100, 25, 100);
    final spacing = safeNumber('spacing', 0, 0, 24);

    final rawPack = properties['style']?.toString()
        ?? c.draft.overrides[name]
        ?? c.draft.componentPack;

    final pack = packNames.contains(rawPack)
        ? rawPack
        : packNames.first;
    return studioCard(padding:const EdgeInsets.all(14),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Row(children:[const Icon(Icons.tune_rounded,color:violet,size:18),const SizedBox(width:7),Expanded(child:Text(uiText(context, 'Properties', 'பண்புகள்'),style:const TextStyle(color:ink,fontWeight:FontWeight.w800,fontSize:13))),if(locked)const Icon(Icons.lock_outline,size:17,color:muted)]),
      const SizedBox(height:4),Text(name,style:const TextStyle(color:muted,fontSize:12)),const Divider(height:23,color:border),
      Text(uiText(context, 'Alignment', 'சீரமைப்பு'),style:const TextStyle(color:muted,fontSize:11)),const SizedBox(height:7),
      SegmentedButton<String>(segments:[
        ButtonSegment(
          value:'left',
          icon:const Icon(Icons.format_align_left,size:17),
          tooltip:uiText(context,'Align left','இடப்புறச் சீரமைப்பு'),
        ),
        ButtonSegment(
          value:'center',
          icon:const Icon(Icons.format_align_center,size:17),
          tooltip:uiText(context,'Align center','மையச் சீரமைப்பு'),
        ),
        ButtonSegment(
          value:'right',
          icon:const Icon(Icons.format_align_right,size:17),
          tooltip:uiText(context,'Align right','வலப்புறச் சீரமைப்பு'),
        ),
      ],
        selected:{align},onSelectionChanged:locked?null:(v)=>edit(()=>propertiesOf(screen,name)['alignment']=v.first)),
      const SizedBox(height:14),Text(uiText(context, 'Width · ${width.round()}%', 'அகலம் · ${width.round()}%')),style:const TextStyle(color:ink,fontSize:11,fontWeight:FontWeight.w700)),
      Slider(value:width,min:40,max:100,divisions:12,onChanged:locked?null:(v)=>edit(()=>propertiesOf(screen,name)['width']=c.draft.snapToGrid?(v/5).round()*5:v)),
      Text(uiText(context, 'Spacing · ${spacing.round()} px', 'இடைவெளி · ${spacing.round()} px')),style:const TextStyle(color:ink,fontSize:11,fontWeight:FontWeight.w700)),
      Slider(value:spacing,min:0,max:24,divisions:12,onChanged:locked?null:(v)=>edit(()=>propertiesOf(screen,name)['spacing']=v)),
      Text(uiText(context, 'Opacity · ${opacity.round()}%', 'ஒளிபுகா நிலை · ${opacity.round()}%')),style:const TextStyle(color:ink,fontSize:11,fontWeight:FontWeight.w700)),
      Slider(value:opacity,min:25,max:100,divisions:15,onChanged:locked?null:(v)=>edit(()=>propertiesOf(screen,name)['opacity']=v)),
      if(name.toLowerCase().contains('image') || (properties['kind']??'').toString().toLowerCase()=='image') ...[
        const Divider(height:23,color:border),Text(uiText(context, 'Image source', 'பட மூலம்'),style:const TextStyle(color:ink,fontSize:12,fontWeight:FontWeight.w800)),
        const SizedBox(height:7),DropdownButtonFormField<int>(key:ValueKey('asset-$name-${c.draft.assets.length}'),
          initialValue:c.draft.assets.isEmpty?null:safeNumber('assetIndex',0,0,(c.draft.assets.length-1).toDouble()).toInt(),
          decoration:InputDecoration(labelText:uiText(context,'Choose uploaded image','பதிவேற்றிய படத்தைத் தேர்ந்தெடு')),
          items:[for(var i=0;i<c.draft.assets.length;i++) DropdownMenuItem(value:i,child:Text(c.draft.assets[i]['name']??'Asset ${i+1}'))],
          onChanged:locked || c.draft.assets.isEmpty ? null : (v)=>edit(()=>propertiesOf(screen,name)['assetIndex']=v??0)),
        if(c.draft.assets.isEmpty)Padding(padding:const EdgeInsets.only(top:6),child:Text(uiText(context, 'Add images in the Brand Assets step · Theme & Brand.', 'பிராண்ட் படங்கள் படியில் படங்களைச் சேர்க்கவும்.'),style:const TextStyle(color:muted,fontSize:11))),
        const SizedBox(height:9),
      ],
      const Divider(height:23,color:border),Text(uiText(context, 'Content label', 'உள்ளடக்கப் பெயர்'),style:const TextStyle(color:ink,fontSize:12,fontWeight:FontWeight.w800)),
      const SizedBox(height:7),TextFormField(key:ValueKey('label-${screen.id}-$name'),
        initialValue:(properties['label']??name).toString(),maxLines:1,
        enabled:!locked,decoration:InputDecoration(hintText:uiText(context,'Displayed text','காட்டப்படும் உரை')),
        onChanged:(value)=>edit(()=>propertiesOf(screen,name)['label']=value)),
      const SizedBox(height:12),Text(uiText(context, 'Component style', 'கூறு வடிவம்'),style:const TextStyle(color:ink,fontSize:12,fontWeight:FontWeight.w800)),const SizedBox(height:8),
      DropdownButtonFormField<String>(key:ValueKey('style-$name-$pack'),initialValue:pack,isExpanded:true,
        decoration:InputDecoration(labelText:uiText(context,'Style pack','பாணித் தொகுப்பு')),items:[for(final p in packNames)DropdownMenuItem(value:p,child:Text(p))],
        onChanged:locked?null:(v)=>edit(()=>propertiesOf(screen,name)['style']=v??pack)),
      const SizedBox(height:12),OutlinedButton.icon(onPressed:locked?null:()=>renameElement(screen,name),icon:const Icon(Icons.edit_outlined,size:17),label:Text(uiText(context, 'Rename layer', 'அடுக்கின் பெயரை மாற்று'))),
      const SizedBox(height:7),OutlinedButton.icon(onPressed:locked?null:()=>editNavigation(screen,name),icon:const Icon(Icons.route_outlined,size:17),label:Text(uiText(context,'Tap action / route','தொடுதல் செயல் / வழி'))),
      const SizedBox(height:7),Wrap(spacing:7,runSpacing:7,children:[
        OutlinedButton.icon(
          onPressed: locked || layerIndex == 0
              ? null
              : () => _moveLayer(screen, layerIndex, layerIndex - 1),
          icon: const Icon(Icons.arrow_upward, size: 16),
          label: Text(uiText(context, 'Move layer up', 'அடுக்கை மேலே நகர்த்து')),
        ),
        OutlinedButton.icon(
          onPressed: locked || layerIndex == screen.elements.length - 1
              ? null
              : () => _moveLayer(screen, layerIndex, layerIndex + 1),
          icon: const Icon(Icons.arrow_downward, size: 16),
          label: Text(uiText(context, 'Move layer down', 'அடுக்கைக் கீழே நகர்த்து')),
        ),
        OutlinedButton.icon(onPressed:locked?null:()=>duplicateElement(screen,name),icon:const Icon(Icons.copy_outlined,size:16),label:Text(uiText(context, 'Duplicate', 'நகலெடு'))),
        OutlinedButton.icon(onPressed:locked?null:()=>removeElement(screen,name),icon:const Icon(Icons.delete_outline,size:16),label:Text(uiText(context, 'Delete', 'நீக்கு'))),
      ]),
      const Divider(height:23,color:border),
      Text(uiText(context, 'Navigation · ${c.draft.rules.where((r)=>r.screenId==screen.id).length} actions', 'வழிசெலுத்தல் · ${c.draft.rules.where((r)=>r.screenId==screen.id).length} செயல்கள்')),style:const TextStyle(fontWeight:FontWeight.w800,color:ink,fontSize:12)),
      const SizedBox(height:7),for(final rule in c.draft.rules.where((r)=>r.screenId==screen.id))Padding(padding:const EdgeInsets.only(bottom:7),child:Text(
        '${rule.source} → ${rule.action == 'Navigate' ? c.draft.screens.where((s)=>s.id==rule.target).map((s)=>s.name).firstOrNull ?? 'Missing' : rule.action}',style:const TextStyle(color:muted,fontSize:11))),
    ]));
  }
}
