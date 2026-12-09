import 'package:flutter/material.dart';
import '../../../core/auth/auth_session.dart';
import '../../../l10n/language_settings.dart';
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
      title:Text(uiText(ctx, 'Add component to this screen', 'இந்தத் திரையில் கூறைச் சேர்க்கவும்')),children:[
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

  Future<void> removeElement(StudioScreen screen,String name) async {
    final controller = widget.controller;
    final originalDraft = controller.draft;
    final revision = controller.localRevision;
    final generation = authSession.generation;
    bool current() =>
        mounted &&
        identical(widget.controller, controller) &&
        identical(controller.draft, originalDraft) &&
        controller.localRevision == revision &&
        authSession.generation == generation &&
        !controller.saving &&
        !originalDraft.approved &&
        originalDraft.screens.contains(screen) &&
        screen.elements.contains(name) &&
        screen.properties[name]?['locked'] != true;

    if (!current()) return;
    bool affected(StudioRule rule) =>
        rule.screenId == screen.id &&
        (rule.source == name ||
            ((rule.action == 'Show / hide' || rule.action == 'Enable / disable') &&
                rule.target == name));
    final impacted = originalDraft.rules.where(affected).toList();
    final featureLinked = screen.features.contains(name);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(uiText(ctx, 'Remove component?', 'கூறை நீக்கவா?')),
        content: SizedBox(
          width: 430,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${screen.name} / $name'),
                const SizedBox(height: 12),
                Text(uiText(ctx,
                  'Affected interactions: ${impacted.length}. These interactions will also be removed.',
                  'பாதிக்கப்படும் தொடர்புகள்: ${impacted.length}. இந்தத் தொடர்புகளும் நீக்கப்படும்.')),
                for (final rule in impacted)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text('${rule.source} → ${rule.action}${rule.target.isEmpty ? '' : ' → ${rule.target}'}'),
                  ),
                if (featureLinked)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(uiText(ctx,
                      'Linked feature "$name" remains in the screen catalogue. Review its implementation and requirement mapping.',
                      '"$name" அம்சம் திரைப் பட்டியலில் இருக்கும். அதன் செயலாக்கத்தையும் தேவை இணைப்புகளையும் மறுபரிசீலனை செய்யவும்.')),
                  ),
                const SizedBox(height: 12),
                Text(uiText(ctx,
                  'Confirmed requirements are not deleted. Review the Blueprint mappings again before approval. You can undo this edit.',
                  'உறுதிப்படுத்தப்பட்ட தேவைகள் நீக்கப்படாது. அங்கீகாரத்திற்கு முன் வடிவமைப்பு இணைப்புகளை மீண்டும் சரிபார்க்கவும். இந்த மாற்றத்தை மீளமைக்கலாம்.')),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false),
            child: Text(uiText(ctx, 'Cancel', 'ரத்து செய்'))),
          FilledButton(onPressed: () => Navigator.pop(ctx, true),
            child: Text(uiText(ctx, 'Remove', 'நீக்கு'))),
        ],
      ),
    );
    if (confirmed != true || !current()) return;
    edit(() {
      screen.elements.remove(name);
      screen.properties.remove(name);
      originalDraft.rules.removeWhere(affected);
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
    var editedLabel = label;

    final edited = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(uiText(dialogContext,
            'Rename UI element', 'UI கூறின் பெயரை மாற்று')),
        content: SizedBox(
          width: 430,
          child: TextFormField(
            initialValue: label,
            autofocus: true,
            onChanged: (value) => editedLabel = value,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(uiText(dialogContext, 'Cancel', 'ரத்து செய்')),
          ),
          FilledButton(
            onPressed: () {
              final value = editedLabel.trim();
              if (value.isNotEmpty) {
                Navigator.pop(dialogContext, value);
              }
            },
            child: Text(uiText(dialogContext, 'Save', 'சேமி')),
          ),
        ],
      ),
    );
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
      if(mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(uiText(context, 'A layer with this name already exists.', 'இந்தப் பெயரில் ஒரு அடுக்கு ஏற்கனவே உள்ளது.'))));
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
      for(final rule in widget.controller.draft.rules.where((r)=>r.screenId==screen.id)){
        if(rule.source==label) rule.source=replacement;
        if((rule.action=='Show / hide' || rule.action=='Enable / disable') && rule.target==label){
          rule.target=replacement;
        }
      }
    });
    setState(()=>selectedElement=replacement);
  }
  Future<void> editNavigation(
    StudioScreen screen,
    String element,
  ) async {
    final controller = widget.controller;
    final originalDraft = controller.draft;
    final revision = controller.localRevision;
    final generation = authSession.generation;

    bool sourceExists() =>
        screen.elements.contains(element) ||
        screen.features.contains(element);

    if (originalDraft.approved ||
        controller.saving ||
        !originalDraft.screens.contains(screen) ||
        !sourceExists() ||
        screen.properties[element]?['locked'] == true) {
      return;
    }

    final destinations = {
      for (final item in originalDraft.screens)
        item.id: item.name,
    };

    if (destinations.isEmpty) return;

    const actions = [
      'Navigate',
      'Popup',
      'Toast',
      'No action',
    ];

    final existing = originalDraft.rules
        .where((r) =>
            r.screenId == screen.id &&
            r.source == element)
        .firstOrNull;

    final previousAction = existing?.action;
    String action = previousAction == null
        ? 'Navigate'
        : actions.contains(previousAction)
            ? previousAction
            : 'No action';

    final previousTarget = existing?.target;
    String target = destinations.containsKey(previousTarget)
        ? previousTarget!
        : '';

    String message =
        existing?.message ?? 'Completed successfully';

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, rebuild) => AlertDialog(
          title: Text(
            '${uiText(ctx, 'Tap action', 'தொடுதல் செயல்')} · $element',
          ),
          content: SizedBox(
            width: 430,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: action,
                    decoration: InputDecoration(
                      labelText: uiText(ctx, 'On tap', 'தொடும்போது'),
                    ),
                    items: [
                      for (final item in actions)
                        DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        ),
                    ],
                    onChanged: (value) =>
                        rebuild(() => action = value ?? action),
                  ),
                  const SizedBox(height: 12),
                  if (action == 'Navigate')
                    DropdownButtonFormField<String>(
                      initialValue: target.isEmpty ? null : target,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: uiText(
                          ctx, 'Open screen', 'திரையைத் திற',
                        ),
                      ),
                      items: [
                        for (final item in destinations.entries)
                          DropdownMenuItem(
                            value: item.key,
                            child: Text(item.value),
                          ),
                      ],
                      onChanged: (value) =>
                          rebuild(() => target = value ?? ''),
                    ),
                  if (action == 'Popup' || action == 'Toast')
                    TextFormField(
                      initialValue: message,
                      decoration: InputDecoration(
                        labelText: uiText(
                          ctx, 'Displayed text', 'காட்டப்படும் உரை',
                        ),
                      ),
                      onChanged: (value) => message = value,
                    ),
                  const SizedBox(height: 10),
                  Text(
                    uiText(
                      ctx,
                      'Preview actions are simulations only.',
                      'முன்னோட்டச் செயல்கள் உருவகப்படுத்தல்கள் மட்டுமே.',
                    ),
                    style: const TextStyle(
                      color: muted,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(
                uiText(ctx, 'Cancel', 'ரத்து செய்'),
              ),
            ),
            FilledButton(
              onPressed: action == 'Navigate' &&
                      !destinations.containsKey(target)
                  ? null
                  : () => Navigator.pop(ctx, true),
              child: Text(
                uiText(
                  ctx, 'Save interaction', 'செயலைச் சேமி',
                ),
              ),
            ),
          ],
        ),
      ),
    );

    if (result != true ||
        !mounted ||
        !identical(widget.controller, controller) ||
        !identical(controller.draft, originalDraft) ||
        controller.localRevision != revision ||
        authSession.generation != generation ||
        controller.saving ||
        originalDraft.approved ||
        !originalDraft.screens.contains(screen) ||
        !sourceExists() ||
        screen.properties[element]?['locked'] == true ||
        !actions.contains(action) ||
        (existing != null &&
         !originalDraft.rules.contains(existing)) ||
        (action == 'Navigate' &&
         !originalDraft.screens.any((s) => s.id == target))) {
      return;
    }

    edit(() {
      final rule = existing ??
          StudioRule(screenId: screen.id, source: element);

      if (existing == null) {
        originalDraft.rules.add(rule);
      }

      rule.action = action;
      rule.target = target;
      rule.message = message;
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
        Text(uiText(context, 'Design editor', 'வடிவமைப்புத் திருத்தி'), style: const TextStyle(fontWeight: FontWeight.w700)),
        studioTag(d.target=='Mobile'?'Mobile 9:19':d.target=='Web'?'Web 16:9':'Desktop 16:10'),
        FilterChip(label:Text(previewClicks?uiText(context, 'Preview on', 'முன்னோட்டம் இயங்குகிறது'):uiText(context, 'Preview off', 'முன்னோட்டம் நிறுத்தப்பட்டுள்ளது')),selected:previewClicks,
          avatar:Icon(previewClicks?Icons.play_arrow_rounded:Icons.touch_app_outlined,size:16),onSelected:(v)=>setState(()=>previewClicks=v)),
        IconButton(tooltip:uiText(context, 'Undo · Ctrl+Z', 'செயலை மீளமை · Ctrl+Z'),onPressed:c.canUndo?c.undo:null,icon:const Icon(Icons.undo_rounded)),
        IconButton(tooltip:uiText(context, 'Redo · Ctrl+Y', 'மீண்டும் செய் · Ctrl+Y'),onPressed:c.canRedo?c.redo:null,icon:const Icon(Icons.redo_rounded)),
        IconButton(tooltip:uiText(context, 'Toggle layers', 'அடுக்குகளைக் காட்டு அல்லது மறை'),onPressed:()=>setState(()=>showLayers=!showLayers),icon:Icon(Icons.layers_outlined,color:showLayers?violet:muted)),
        IconButton(tooltip:uiText(context, 'Edit selected component', 'தேர்ந்தெடுத்த கூறைத் திருத்து'),onPressed:d.approved||selectedElement==null?null:openComponentEditor,icon:const Icon(Icons.edit_outlined)),
        IconButton(tooltip:uiText(context, 'Fullscreen canvas', 'முழுத்திரை வடிவமைப்பு'),onPressed:()=>showDialog<void>(context:context,builder:(ctx)=>Dialog(insetPadding:const EdgeInsets.all(12),child:SingleChildScrollView(child:Column(children:[Align(alignment:Alignment.centerRight,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))),StudioVisualCanvas(controller:c,navigation:false,interactive:previewClicks,simulation:simulation,onElement:handleElementTap)])))),icon:const Icon(Icons.open_in_full)),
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
          final controller = widget.controller;
          final originalDraft = controller.draft;
          final revision = controller.localRevision;

          if (originalDraft.approved || controller.saving) return;

          final ok = await confirmAction(
            context,
            uiText(context, 'Rebuild all layouts?', 'அனைத்து தளவமைப்புகளையும் மீண்டும் உருவாக்கவா?'),
            uiText(context,
              'This replaces existing layer arrangements with suggested ones. Create a snapshot first to preserve your current design.',
              'தற்போதைய அடுக்கு அமைப்புகள் மாற்றப்படும். உங்கள் வடிவமைப்பைப் பாதுகாக்க முதலில் ஒரு நிலைப்பதிவை உருவாக்கவும்.'),
          );

          if (ok &&
              mounted &&
              identical(widget.controller, controller) &&
              identical(controller.draft, originalDraft) &&
              controller.localRevision == revision &&
              !controller.saving &&
              !originalDraft.approved) {
            edit((){for(final screen in d.screens) {
            _generate(screen);
          }});
          }
        },icon:const Icon(Icons.auto_fix_high_outlined,size:17),label:Text(uiText(context, 'Rebuild layout', 'தளவமைப்பை மீண்டும் உருவாக்கு'))),
      ])),const SizedBox(height:12),
      LayoutBuilder(builder:(context,size){
        final left=_layers(c);
        final center=StudioVisualCanvas(controller:c,navigation:false,interactive:previewClicks,simulation:simulation,onElement:handleElementTap,onScreen:(i)=>setState(()=>selected=i),selectedScreen:active?.id,selectedElement:selectedElement);
        return size.maxWidth>650?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[if(showLayers)...[SizedBox(width:220,child:left),const SizedBox(width:10)],Expanded(child:center)]):Column(children:[if(showLayers)left,center]);
      }),
      const SizedBox(height:17),Wrap(spacing:10,runSpacing:10,children:[OutlinedButton.icon(onPressed:d.approved?null:()=>widget.controller.snapshot(),icon:const Icon(Icons.history_rounded),label:Text(uiText(context, 'Create local snapshot', 'உள்ளூர் நிலைப்பதிவை உருவாக்கு'))),FilledButton.icon(onPressed:widget.onContinue,icon:const Icon(Icons.arrow_forward_rounded),label:Text(uiText(context, 'Review designs', 'வடிவமைப்புகளை மதிப்பாய்வு செய்')))]),
    ])));
  }
  void openComponentEditor(){
    if(selectedElement==null)return;
    showDialog<void>(context:context,builder:(ctx)=>Dialog(child:SizedBox(width:450,height:650,child:AnimatedBuilder(animation:widget.controller,builder:(context,_)=>SingleChildScrollView(child:Column(children:[Align(alignment:Alignment.centerRight,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close))),_inspector(widget.controller)]))))));
  }
  void _refresh(VoidCallback action)=>setState(action);
}
