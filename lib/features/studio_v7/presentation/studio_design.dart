import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_visual_canvas.dart';
import '../domain/studio_layout_seed.dart';
import 'studio_behavior_preview.dart';
import 'studio_stitch_dialog.dart';
part 'studio_design_panels.dart';

/// Safe blueprint mockup: no customer app/backend is executed in the preview.
class StudioDesignWorkspace extends StatefulWidget {
  const StudioDesignWorkspace({super.key,required this.controller,required this.onContinue});
  final StudioController controller;
  final VoidCallback onContinue;
  @override
  State<StudioDesignWorkspace> createState()=>_StudioDesignWorkspaceState();
}
class _StudioDesignWorkspaceState extends State<StudioDesignWorkspace> {
  int selected=0;
  String? selectedElement;
  bool showLayers=true;
  bool previewClicks=false;


  @override
  void initState(){super.initState();WidgetsBinding.instance.addPostFrameCallback((_) {if(mounted) _generateMissing();});}
  void _generateMissing(){
    final d=widget.controller.draft;
    if(d.screens.any((s)=>!s.generated)) {
      widget.controller.change(() {
      for(final screen in d.screens.where((s)=>!s.generated)) {
        _generate(screen);
      }
    });
    }
  }
  void _generate(StudioScreen screen)=>seedStudioLayout(screen);
  final simulation=StudioBehaviorPreview();
  void handleElementTap(int screenIndex, String element) {
    final d=widget.controller.draft;
    if(!previewClicks) {
      setState(() { selected=screenIndex; selectedElement=element; });
      openComponentEditor();
      return;
    }
    final screen=d.screens[screenIndex];
    simulation.run(context, d, screen, element, onNavigate:(id){
      final target=d.screens.indexWhere((s)=>s.id==id);
      if(target>=0)setState((){selected=target;selectedElement=null;});
    },onChanged:()=>setState((){}));
  }

  StudioScreen? get active {
    final screens=widget.controller.draft.screens;
    if(screens.isEmpty)return null;
    return screens[selected.clamp(0,screens.length-1).toInt()];
  }
  void edit(VoidCallback f)=>widget.controller.change(f);
  Map<String,dynamic> propertiesOf(StudioScreen screen, String element) =>
    screen.properties.putIfAbsent(element, () => <String,dynamic>{});

  String uniqueName(StudioScreen screen, String kind) {
    if (!screen.elements.contains(kind)) return kind;
    var n = 2;
    while (screen.elements.contains('$kind $n')) { n++; }
    return '$kind $n';
  }

  Future<void> addElement(StudioScreen screen) async {
    final controller = widget.controller;
    final originalDraft = controller.draft;
    final revision = controller.localRevision;
    if (originalDraft.approved || controller.saving ||
        !originalDraft.screens.contains(screen)) {
      return;
    }
    final chosen = await showDialog<String>(context:context,builder:(ctx)=>SimpleDialog(
      title:const Text('Add component to this screen'),children:[
        for(final kind in componentKinds) SimpleDialogOption(
          onPressed:()=>Navigator.pop(ctx,kind),child:Row(children:[const Icon(Icons.add_box_outlined,size:18,color:violet),const SizedBox(width:9),Text(kind)])),
      ],));
    if (chosen == null ||
        !mounted ||
        !identical(widget.controller, controller) ||
        !identical(controller.draft, originalDraft) ||
        controller.localRevision != revision ||
        controller.saving ||
        originalDraft.approved ||
        !originalDraft.screens.contains(screen)) {
      return;
    }
    final label = uniqueName(screen, chosen);
    edit(() {screen.elements.add(label);propertiesOf(screen,label)['kind']=chosen;});
    setState(() => selectedElement = label);
  }

  void removeElement(StudioScreen screen,String name) {
    if (propertiesOf(screen,name)['locked'] == true) return;
    edit(() {
      screen.elements.remove(name);
      screen.properties.remove(name);
      widget.controller.draft.rules.removeWhere((r) => r.screenId == screen.id && r.source == name);
    });
    if (selectedElement == name) setState(() => selectedElement = null);
  }

  void duplicateElement(StudioScreen screen,String name) {
    if (propertiesOf(screen,name)['locked'] == true) return;
    final label = uniqueName(screen, '$name copy');
    edit(() {
      final at = screen.elements.indexOf(name);
      screen.elements.insert(at+1,label);
      screen.properties[label] = Map<String,dynamic>.from(screen.properties[name] ?? <String,dynamic>{});
    });
    setState(() => selectedElement = label);
  }

  Future<void> renameElement(StudioScreen screen,String label) async {
    final controller = widget.controller;
    final originalDraft = controller.draft;
    final revision = controller.localRevision;
    if (originalDraft.approved || controller.saving ||
        !originalDraft.screens.contains(screen) ||
        !screen.elements.contains(label) ||
        screen.properties[label]?['locked'] == true) {
      return;
    }
    final edited = await editText(context,title:'Rename UI element',initial:label);
    if (edited == null ||
        !mounted ||
        !identical(widget.controller, controller) ||
        !identical(controller.draft, originalDraft) ||
        controller.localRevision != revision ||
        controller.saving ||
        originalDraft.approved ||
        !originalDraft.screens.contains(screen) ||
        !screen.elements.contains(label) ||
        screen.properties[label]?['locked'] == true) {
      return;
    }
    final replacement = edited.trim();
    if (replacement.isEmpty || replacement == label) {
      return;
    }
    if(screen.elements.contains(replacement)){
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('A layer with this name already exists.')));
      return;
    }
    edit(() {
      final i=screen.elements.indexOf(label);
      if(i>=0)screen.elements[i]=replacement;
      if(screen.properties.containsKey(label))screen.properties[replacement]=screen.properties.remove(label)!;
      final map=propertiesOf(screen,replacement);
      map.putIfAbsent('kind',()=>label.toLowerCase().contains('button')?'Button':
        label.toLowerCase().contains('search')?'Search':
        label.toLowerCase().contains('card')?'Card':
        label.toLowerCase().contains('image')?'Image':
        label.toLowerCase().contains('input')?'Input': 'Header');
      for(final rule in widget.controller.draft.rules.where((r)=>r.screenId==screen.id && r.source==label)){
        rule.source=replacement;
      }
    });
    setState(()=>selectedElement=replacement);
  }
  Future<void> editNavigation(StudioScreen screen,String element) async {
    final controller = widget.controller;
    final originalDraft = controller.draft;
    final revision = controller.localRevision;
    if (originalDraft.approved || controller.saving ||
        !originalDraft.screens.contains(screen)) {
      return;
    }
    final existing=widget.controller.draft.rules.where((r)=>r.screenId==screen.id && r.source==element).firstOrNull;
    String action=existing?.action??'Navigate';
    String target=existing?.target??widget.controller.draft.screens.first.id;
    String message=existing?.message??'Completed successfully';
    final result=await showDialog<bool>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,rebuild)=>AlertDialog(
      title:Text('Tap action · $element'),content:SizedBox(width:430,child:Column(mainAxisSize:MainAxisSize.min,children:[
        DropdownButtonFormField<String>(initialValue:action,decoration:const InputDecoration(labelText:'On tap'),items:[for(final a in ['Navigate','Popup','Toast','No action'])DropdownMenuItem(value:a,child:Text(a))],onChanged:(v)=>rebuild(()=>action=v??action)),
        const SizedBox(height:12),
        if(action=='Navigate')DropdownButtonFormField<String>(initialValue:widget.controller.draft.screens.any((s)=>s.id==target)?target:widget.controller.draft.screens.first.id,decoration:const InputDecoration(labelText:'Open screen'),items:[for(final s in widget.controller.draft.screens)DropdownMenuItem(value:s.id,child:Text(s.name))],onChanged:(v)=>target=v??target),
        if(action=='Popup'||action=='Toast')TextFormField(initialValue:message,decoration:const InputDecoration(labelText:'Displayed text'),onChanged:(v)=>message=v),
        const SizedBox(height:10),const Text('The click-through preview simulates the defined action; it does not execute a customer transaction.',style:TextStyle(color:muted,fontSize:11)),
      ])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save interaction'))],
    )));
    if (result != true ||
        !mounted ||
        !identical(widget.controller, controller) ||
        !identical(controller.draft, originalDraft) ||
        controller.localRevision != revision ||
        controller.saving ||
        originalDraft.approved ||
        !originalDraft.screens.contains(screen) ||
        (!screen.elements.contains(element) &&
         !screen.features.contains(element)) ||
        (existing != null && !originalDraft.rules.contains(existing)) ||
        (action == 'Navigate' &&
         !originalDraft.screens.any((s) => s.id == target))) {
      return;
    }
    edit((){
      final rule=existing??StudioRule(screenId:screen.id,source:element);
      if(existing==null)widget.controller.draft.rules.add(rule);
      rule.action=action;rule.target=target;rule.message=message;
    });
  }
  @override
  Widget build(BuildContext context) {
    final c=widget.controller,d=c.draft;
    return CallbackShortcuts(
      bindings:<ShortcutActivator,VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.keyZ,control:true):c.undo,
        const SingleActivator(LogicalKeyboardKey.keyY,control:true):c.redo,
      },
      child:Focus(autofocus:true,child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      studioCard(padding:const EdgeInsets.symmetric(horizontal:14,vertical:11),child:Wrap(spacing:7,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:[
        const Text('Design editor', style: TextStyle(fontWeight: FontWeight.w700)),
        studioTag(d.target=='Mobile'?'Mobile 9:19':d.target=='Web'?'Web 16:9':'Desktop 16:10'),
        FilterChip(label:Text(previewClicks?'Preview on':'Preview off'),selected:previewClicks,
          avatar:Icon(previewClicks?Icons.play_arrow_rounded:Icons.touch_app_outlined,size:16),onSelected:(v)=>setState(()=>previewClicks=v)),
        IconButton(tooltip:'Undo · Ctrl+Z',onPressed:c.canUndo?c.undo:null,icon:const Icon(Icons.undo_rounded)),
        IconButton(tooltip:'Redo · Ctrl+Y',onPressed:c.canRedo?c.redo:null,icon:const Icon(Icons.redo_rounded)),
        IconButton(tooltip:'Toggle layers',onPressed:()=>setState(()=>showLayers=!showLayers),icon:Icon(Icons.layers_outlined,color:showLayers?violet:muted)),
        IconButton(tooltip:'Edit selected component',onPressed:d.approved||selectedElement==null?null:openComponentEditor,icon:const Icon(Icons.edit_outlined)),
        IconButton(tooltip:'Fullscreen canvas',onPressed:()=>showDialog<void>(context:context,builder:(ctx)=>Dialog(insetPadding:const EdgeInsets.all(12),child:SingleChildScrollView(child:Column(children:[Align(alignment:Alignment.centerRight,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))),StudioVisualCanvas(controller:c,navigation:false,interactive:previewClicks,simulation:simulation,onElement:handleElementTap)])))),icon:const Icon(Icons.open_in_full)),
        if (c.canUseServerAi)
          OutlinedButton.icon(
            onPressed: c.saving ? null : () => showDialog<void>(
              context: context, barrierDismissible: false,
              builder: (ctx) => StudioStitchDialog(controller: c),
            ),
            icon: const Icon(Icons.auto_awesome, size: 17),
            label: const Text('Google Stitch'),
          ),
        OutlinedButton.icon(onPressed:d.approved?null:()async{
          final ok=await confirmAction(context,'Rebuild all layouts?',
            'This replaces existing layer arrangements with suggested ones. Create a snapshot first to preserve your current design.');
          if(ok) {
            edit((){for(final screen in d.screens) {
            _generate(screen);
          }});
          }
        },icon:const Icon(Icons.auto_fix_high_outlined,size:17),label:const Text('Rebuild layout')),
      ])),const SizedBox(height:12),
      LayoutBuilder(builder:(context,size){
        final left=_layers(c);
        final center=StudioVisualCanvas(controller:c,navigation:false,interactive:previewClicks,simulation:simulation,onElement:handleElementTap,onScreen:(i)=>setState(()=>selected=i),selectedScreen:active?.id,selectedElement:selectedElement);
        return size.maxWidth>650?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[if(showLayers)...[SizedBox(width:220,child:left),const SizedBox(width:10)],Expanded(child:center)]):Column(children:[if(showLayers)left,center]);
      }),
      const SizedBox(height:17),Wrap(spacing:10,runSpacing:10,children:[OutlinedButton.icon(onPressed:d.approved?null:()=>widget.controller.snapshot(),icon:const Icon(Icons.history_rounded),label:const Text('Create local snapshot')),FilledButton.icon(onPressed:widget.onContinue,icon:const Icon(Icons.arrow_forward_rounded),label:const Text('Review designs'))]),
    ])));
  }
  void openComponentEditor(){
    if(selectedElement==null)return;
    showDialog<void>(context:context,builder:(ctx)=>Dialog(child:SizedBox(width:450,height:650,child:AnimatedBuilder(animation:widget.controller,builder:(context,_)=>SingleChildScrollView(child:Column(children:[Align(alignment:Alignment.centerRight,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))),_inspector(widget.controller)]))))));
  }
  void _refresh(VoidCallback action)=>setState(action);
}
