import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../../../core/auth/auth_session.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_behavior_preview.dart';
import '../domain/studio_layout_seed.dart';

/// Shared movable frames and saved navigation links, used by both workspaces.
class StudioVisualCanvas extends StatefulWidget {
  const StudioVisualCanvas({super.key,required this.controller,this.onElement,this.onScreen,this.navigation=true,this.interactive=false,this.simulation,this.selectedElement,this.selectedScreen});
  final StudioController controller;
  final void Function(int,String)? onElement;
  final void Function(int)? onScreen;
  final bool navigation,interactive;
  final StudioBehaviorPreview? simulation;
  final String? selectedElement,selectedScreen;
  @override
  State<StudioVisualCanvas> createState()=>_StudioVisualCanvasState();
}
class _StudioVisualCanvasState extends State<StudioVisualCanvas>{
  final transform=TransformationController();
  final canvasKey=GlobalKey();
  final Map<String,Map<String,GlobalKey>> elementKeys={};
  Map<String,Offset> anchorOffsets={};
  Map<String,GlobalKey> keysFor(StudioScreen screen){final keys=elementKeys.putIfAbsent(screen.id,()=>{});keys.removeWhere((name, _) => !screen.elements.contains(name));for(final name in screen.elements){keys.putIfAbsent(name,()=>GlobalKey());}return keys;}
  void measureAnchors(Map<String,Offset> positions){
    WidgetsBinding.instance.addPostFrameCallback((_){
      if(!mounted)return;final box=canvasKey.currentContext?.findRenderObject();if(box is! RenderBox||!box.hasSize)return;
      final next=<String,Offset>{};
      for(final screen in d.screens){final pos=positions[screen.id];if(pos==null)continue;for(final entry in (elementKeys[screen.id]??<String,GlobalKey>{}).entries){final rb=entry.value.currentContext?.findRenderObject();if(rb is RenderBox&&rb.hasSize){final point=rb.localToGlobal(Offset(rb.size.width,rb.size.height/2),ancestor:box)-pos;if(point.dy>=0&&point.dy<=frameHeight)next['${screen.id}|${entry.key}']=point;}}}
      if(next.length!=anchorOffsets.length||next.entries.any((e)=>anchorOffsets[e.key]==null||(anchorOffsets[e.key]!-e.value).distance>1)){setState(()=>anchorOffsets=next);}
    });
  }
  String? source,component,dragId;

  StudioController? connectionController;
  StudioDraft? connectionDraft;
  int? connectionGeneration;
  int? connectionRevision;

  bool get connectionIsCurrent =>
      identical(connectionController, widget.controller) &&
      identical(connectionDraft, d) &&
      connectionGeneration == authSession.generation &&
      connectionRevision == widget.controller.localRevision;

  void clearConnection() {
    source = null;
    component = null;
    connectionController = null;
    connectionDraft = null;
    connectionGeneration = null;
    connectionRevision = null;
  }
  Offset? dragPosition;
  StudioController? dragController;
  StudioDraft? dragDraft;
  int? dragRevision;
  int? dragGeneration;

  bool get canMove =>
      !pan && !d.approved && !widget.controller.saving;

  bool get dragIsCurrent =>
      dragId != null &&
      dragPosition != null &&
      canMove &&
      identical(dragController, widget.controller) &&
      identical(dragDraft, d) &&
      dragRevision == widget.controller.localRevision &&
      dragGeneration == authSession.generation &&
      d.screens.any((screen) => screen.id == dragId);

  void clearDrag() {
    dragId = null;
    dragPosition = null;
    dragController = null;
    dragDraft = null;
    dragRevision = null;
    dragGeneration = null;
  }

  void startFrameDrag(StudioScreen screen) {
    if (!canMove || !d.screens.contains(screen)) return;

    final index = d.screens.indexOf(screen);
    final initialPosition = position(index);

    setState(() {
      dragId = screen.id;
      dragPosition = initialPosition;
      dragController = widget.controller;
      dragDraft = d;
      dragRevision = widget.controller.localRevision;
      dragGeneration = authSession.generation;
    });
  }

  void updateFrameDrag(DragUpdateDetails details) {
    if (!dragIsCurrent) {
      setState(clearDrag);
      return;
    }

    final scale = transform.value.getMaxScaleOnAxis();
    if (!scale.isFinite || scale <= 0) {
      setState(clearDrag);
      return;
    }

    setState(() {
      dragPosition = Offset(
        (dragPosition!.dx + details.delta.dx / scale)
            .clamp(0, 6000).toDouble(),
        (dragPosition!.dy + details.delta.dy / scale)
            .clamp(0, 6000).toDouble(),
      );
    });
  }

  void finishFrameDrag() {
    final valid = dragIsCurrent;
    final id = dragId;
    final position = dragPosition;

    setState(clearDrag);

    if (valid && id != null && position != null) {
      widget.controller.change(() {
        d.framePositions[id] = [position.dx, position.dy];
      });
    }
  }
  bool pan=false;
  double zoom=0.65;
  @override void initState(){super.initState();transform.value=Matrix4.diagonal3Values(zoom,zoom,1);
    WidgetsBinding.instance.addPostFrameCallback((_){if(mounted&&widget.controller.draft.screens.any((s)=>!s.generated)) {
      widget.controller.change((){for(final s in widget.controller.draft.screens.where((s)=>!s.generated)) {
      seedStudioLayout(s);
    }});
    }});
  }
  @override void dispose(){transform.dispose();super.dispose();}
  StudioDraft get d=>widget.controller.draft;
  double get frameWidth=>d.target=='Mobile'?258: d.target=='Desktop'?560:488;
  double get frameHeight=>d.target=='Mobile'?555:d.target=='Desktop'?370:325;
  Offset position(int i) {
    final screen = d.screens[i];

    if (dragId == screen.id && dragIsCurrent) {
      return dragPosition!;
    }

    final fallback = Offset(
      40 + (i % 4) * (frameWidth + 100),
      40 + (i ~/ 4) * (frameHeight + 90),
    );

    final xy = d.framePositions[screen.id];

    if (xy == null ||
        xy.length < 2 ||
        !xy[0].isFinite ||
        !xy[1].isFinite) {
      return fallback;
    }

    return Offset(
      xy[0].clamp(0, 6000).toDouble(),
      xy[1].clamp(0, 6000).toDouble(),
    );
  }

  void setZoom(double v){setState(()=>zoom=v.clamp(.12,2.0).toDouble());transform.value=Matrix4.diagonal3Values(zoom,zoom,1);}
  void connect(StudioScreen target){
    if (!connectionIsCurrent) {
      setState(clearConnection);
      return;
    }
    if (d.approved || widget.controller.saving ||
        source == null || component == null ||
        !d.screens.contains(target)) {
      return;
    }
    final origin = d.screens.where((s) => s.id == source).firstOrNull;
    if (origin == null ||
        (!origin.elements.contains(component) &&
         !origin.features.contains(component))) {
      setState(clearConnection);
      return;
    }
    if(source==target.id){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(uiText(context, 'Choose a different destination screen.', 'வேறொரு இலக்குத் திரையைத் தேர்ந்தெடுக்கவும்.'))));return;}
    final c=widget.controller;
    c.change((){final existing=d.rules.where((r)=>r.screenId==source&&r.source==component&&r.action=='Navigate').firstOrNull;
      if(existing!=null){existing.target=target.id;d.rules.removeWhere((r)=>r!=existing&&r.screenId==source&&r.source==component&&r.action=='Navigate');}else {
        d.rules.add(StudioRule(screenId:source!,source:component!,target:target.id));
      }});
    setState(clearConnection);
  }
  void selectScreen(int i){if(widget.navigation&&component!=null){connect(d.screens[i]);return;}widget.onScreen?.call(i);widget.controller.change(()=>d.selectedScreenId=d.screens[i].id);setState(()=>source=d.screens[i].id);}
  void selectElement(int i, String element) {
    if (i < 0 || i >= d.screens.length) return;

    if (!widget.navigation) {
      widget.onElement?.call(i, element);
      return;
    }

    if (d.approved || widget.controller.saving) return;

    final screen = d.screens[i];

    if (component != null && !connectionIsCurrent) {
      setState(clearConnection);
    }

    if (component != null && source != screen.id) {
      connect(screen);
      return;
    }

    if (!screen.elements.contains(element) &&
        !screen.features.contains(element)) {
      return;
    }

    if (screen.properties[element]?['locked'] == true) {
      return;
    }

    setState(() {
      source = screen.id;
      component = element;
      connectionController = widget.controller;
      connectionDraft = d;
      connectionGeneration = authSession.generation;
      connectionRevision = widget.controller.localRevision;
    });
  }

  Future<void> editLink(StudioRule r)async{
    final controller = widget.controller;
    final originalDraft = d;
    final revision = controller.localRevision;
    final generation = authSession.generation;
    if (d.approved || controller.saving || !d.rules.contains(r)) {
      return;
    }
    String target=r.target;final result=await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(title:Text(uiText(ctx, 'Destination · ${r.source}', 'இலக்கு · ${r.source}')),children:[for(final s in d.screens.where((s)=>s.id!=r.screenId))SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,s.id),child:Text(s.name)),SimpleDialogOption(onPressed:()=>Navigator.pop(ctx,'delete'),child:Text(uiText(ctx, 'Delete connection', 'இணைப்பை நீக்கு')))]));if (result == null ||
        !mounted ||
        !identical(widget.controller, controller) ||
        !identical(d, originalDraft) ||
        controller.localRevision != revision ||
        authSession.generation != generation ||
        controller.saving ||
        d.approved ||
        !d.rules.contains(r) ||
        (result != 'delete' &&
         !d.screens.any((s) => s.id == result && s.id != r.screenId))) {
      return;
    }
    widget.controller.change((){if(result=='delete'){d.rules.remove(r);}else{target=result;r.target=target;}});}
  @override Widget build(BuildContext context){final c=widget.controller;return AnimatedBuilder(animation:c,builder:(context,_){
    final positions={for(int i=0;i<d.screens.length;i++)d.screens[i].id:position(i)};
    elementKeys.removeWhere((id, _) => !positions.containsKey(id));
    final w=positions.values.fold<double>(1400,(a,p)=>p.dx+frameWidth+100>a?p.dx+frameWidth+100:a);
    final h=positions.values.fold<double>(850,(a,p)=>p.dy+frameHeight+100>a?p.dy+frameHeight+100:a);
    measureAnchors(positions);
    final links=d.rules.where((r)=>r.action=='Navigate'&&positions.containsKey(r.screenId)&&positions.containsKey(r.target)).toList();
    return studioCard(padding:EdgeInsets.zero,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Padding(padding:const EdgeInsets.all(8),child:Wrap(spacing:4,crossAxisAlignment:WrapCrossAlignment.center,children:[
        if(widget.navigation)Text(uiText(context, 'Navigation workspace', 'வழிசெலுத்தல் பணியிடம்'),style:const TextStyle(fontWeight:FontWeight.bold)),
        IconButton(tooltip:uiText(context, 'Select / move', 'தேர்ந்தெடு / நகர்த்து'),onPressed:()=>setState(()=>pan=false),icon:Icon(Icons.mouse,color:pan?muted:violet)),
        IconButton(tooltip:uiText(context, 'Pan', 'நகர்த்திப் பார்'),onPressed:()=>setState(()=>pan=true),icon:Icon(Icons.pan_tool_outlined,color:pan?violet:muted)),
        IconButton(tooltip:uiText(context, 'Undo', 'செயல்நீக்கு'),onPressed:c.canUndo?c.undo:null,icon:const Icon(Icons.undo)),IconButton(tooltip:uiText(context, 'Redo', 'மீண்டும் செய்'),onPressed:c.canRedo?c.redo:null,icon:const Icon(Icons.redo)),
        IconButton(tooltip:uiText(context, 'Zoom out', 'சிறிதாக்கு'),onPressed:()=>setZoom(zoom-.1),icon:const Icon(Icons.zoom_out)),Text('${(zoom*100).round()}%'),IconButton(tooltip:uiText(context, 'Zoom in', 'பெரிதாக்கு'),onPressed:()=>setZoom(zoom+.1),icon:const Icon(Icons.zoom_in)),
        IconButton(tooltip:uiText(context, 'Fit all', 'அனைத்தையும் பொருத்து'),onPressed:()=>setZoom((MediaQuery.sizeOf(context).width-320)/w),icon:const Icon(Icons.fit_screen)),
        if(widget.navigation)IconButton(tooltip:uiText(context, 'Fullscreen', 'முழுத்திரை'),onPressed:()=>showDialog<void>(context:context,builder:(ctx)=>Dialog(insetPadding:const EdgeInsets.all(8),child:SingleChildScrollView(child:Column(children:[Align(alignment:Alignment.centerRight,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))),StudioVisualCanvas(controller:c)])))),icon:const Icon(Icons.open_in_full)),
        if(component!=null)TextButton(onPressed:()=>setState(clearConnection),child:Text(uiText(context, 'Choose destination for $component · Cancel', '$component க்கு இலக்கைத் தேர்ந்தெடு · ரத்து செய்'))),
      ])),
      SizedBox(height:(MediaQuery.sizeOf(context).height-300).clamp(400.0,850.0).toDouble(),child:LayoutBuilder(builder:(context,b)=>Stack(children:[
        Positioned.fill(child:InteractiveViewer(transformationController:transform,constrained:false,panEnabled:pan,boundaryMargin:const EdgeInsets.all(500),minScale:.12,maxScale:2,child:SizedBox(width:w,height:h,child:Stack(key:canvasKey,children:[
          Positioned.fill(child:CustomPaint(painter:_LinkPainter(positions,links,frameWidth,frameHeight,anchorOffsets))),
          for(int i=0;i<d.screens.length;i++)Positioned(left:position(i).dx,top:position(i).dy,width:frameWidth,child:Column(children:[
            GestureDetector(
              key: ValueKey('canvas-frame-${d.screens[i].id}'),
              onTap:()=>selectScreen(i),
              onPanStart:canMove ? (_) => startFrameDrag(d.screens[i]) : null,
              onPanUpdate:canMove ? updateFrameDrag : null,
              onPanEnd:canMove ? (_) => finishFrameDrag() : null,
              onPanCancel:canMove ? () => setState(clearDrag) : null,child:Container(width:frameWidth,padding:const EdgeInsets.all(8),color:source==d.screens[i].id?const Color(0xFFE8DCFF):Colors.white,child:Row(children:[const Icon(Icons.drag_indicator,size:18),Expanded(child:Text(d.screens[i].name,overflow:TextOverflow.ellipsis)),const Icon(Icons.ads_click,size:16)]))),
            GestureDetector(onTap:()=>selectScreen(i),child:PreviewPhone(draft:d,screen:d.screens[i],wide:d.target!='Mobile',elementKeys:keysFor(d.screens[i]),state:widget.interactive?(widget.simulation?.states[d.screens[i].id]??'Default'):'Default',hiddenElements:widget.interactive?widget.simulation?.hidden[d.screens[i].id]??const <String>{}:const <String>{},disabledElements:widget.interactive?widget.simulation?.disabled[d.screens[i].id]??const <String>{}:const <String>{},selectedElement:widget.selectedScreen==d.screens[i].id?widget.selectedElement:source==d.screens[i].id?component:null,onElementTap:(e)=>selectElement(i,e))),
          ])),
          if(widget.navigation)for(final r in links)Positioned(left:(positions[r.screenId]!.dx+positions[r.target]!.dx+frameWidth)/2,top:(positions[r.screenId]!.dy+positions[r.target]!.dy)/2+frameHeight*.55,child:ActionChip(label:Text(r.source,style:const TextStyle(fontSize:10)),onPressed:d.approved || c.saving ? null : ()=>editLink(r))),
        ])))),
        Positioned(right:8,bottom:8,child:IgnorePointer(child:Container(width:120,height:78,color:Colors.white,child:CustomPaint(painter:_MiniMap(positions,w,h,frameWidth,frameHeight))))),
      ]))),
      Padding(padding:const EdgeInsets.all(10),child:Text(widget.navigation?'${d.screens.length} screens · ${links.length} routes • Drag a screen header to move it; click a component, then a destination screen.':'Drag screen headers to reposition. Click an element to edit or simulate.',style:const TextStyle(color:muted,fontSize:11))),
    ]));
  });}
}
class _LinkPainter extends CustomPainter{
  _LinkPainter(this.positions,this.rules,this.w,this.h,this.anchors);final Map<String,Offset> positions,anchors;final List<StudioRule> rules;final double w,h;
  @override void paint(Canvas c,Size size){final dots=Paint()..color=const Color(0xFFDCD7E8);for(double x=0;x<size.width;x+=25){for(double y=0;y<size.height;y+=25) {
    c.drawCircle(Offset(x,y),.8,dots);
  }}final p=Paint()..color=violet..strokeWidth=2.5..style=PaintingStyle.stroke;for(final r in rules){final a=positions[r.screenId]!+(anchors['${r.screenId}|${r.source}']??Offset(w,h*.6)),b=positions[r.target]!+Offset(0,h*.5);final mid=(a.dx+b.dx)/2;c.drawPath(Path()..moveTo(a.dx,a.dy)..cubicTo(mid,a.dy,mid,b.dy,b.dx,b.dy),p);c.drawPath(Path()..moveTo(b.dx-10,b.dy-6)..lineTo(b.dx,b.dy)..lineTo(b.dx-10,b.dy+6),p);}}
  @override bool shouldRepaint(covariant _LinkPainter old)=>true;
}
class _MiniMap extends CustomPainter{
  _MiniMap(this.positions,this.w,this.h,this.fw,this.fh);final Map<String,Offset> positions;final double w,h,fw,fh;
  @override void paint(Canvas c,Size size){final p=Paint()..color=violet.withValues(alpha:.45);for(final o in positions.values) {
    c.drawRect(Rect.fromLTWH(o.dx/w*size.width,o.dy/h*size.height,fw/w*size.width,fh/h*size.height),p);
  }}
  @override bool shouldRepaint(covariant _MiniMap old)=>true;
}
