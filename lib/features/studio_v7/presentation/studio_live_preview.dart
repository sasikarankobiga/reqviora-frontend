import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_behavior_preview.dart';
class StudioLivePreview extends StatefulWidget {
  const StudioLivePreview({super.key,required this.controller,this.compact=false,this.interactive=false,this.showScreenPicker=false});
  final StudioController controller;
  final bool compact,interactive,showScreenPicker;
  static const devices=['Mobile','Tablet','Web','Desktop'];
  static const states=['Default','Loading','Success','Error','Empty','Disabled'];
  @override State<StudioLivePreview> createState()=>_StudioLivePreviewState();
}
class _StudioLivePreviewState extends State<StudioLivePreview>{
  final simulation=StudioBehaviorPreview();
  String? lastScreen,lastState,previewScreenId,previewDevice;
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.controller,builder:(context,_){
    final d=widget.controller.draft;
    final selected = previewScreenId ?? d.selectedScreenId;
    final screen=d.screens.where((s)=>s.id==selected).firstOrNull??d.screens.firstOrNull;
    final configured=d.screenStates[screen?.id]??'Default';
    if(lastScreen!=screen?.id||lastState!=configured){simulation.reset();lastScreen=screen?.id;lastState=configured;}
    final state=widget.interactive?(simulation.states[screen?.id]??configured):'Default';
    final device = previewDevice ?? d.target;
    final phone = Center(child:FittedBox(fit:BoxFit.scaleDown,child:PreviewPhone(draft:d,screen:screen,device:device,wide:device!='Mobile',state:state,
      onNavigate: widget.interactive ? (id) => setState(() => previewScreenId = id) : null,
      hiddenElements:simulation.hidden[screen?.id]??const <String>{},disabledElements:simulation.disabled[screen?.id]??const <String>{},
      onElementTap:!widget.interactive||screen==null?null:(element)=>simulation.run(context,d,screen,element,onNavigate:(id){
        if(d.screens.any((s)=>s.id==id))setState(()=>previewScreenId=id);
      },onChanged:()=>setState((){})))));
    return studioCard(padding: const EdgeInsets.all(10), child: widget.showScreenPicker
      ? Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Preview uses your current project draft. Interactions are simulated.'),
          DropdownButton<String>(key: const ValueKey('studio-preview-device'), isExpanded: true,
            value: StudioLivePreview.devices.contains(device) ? device : 'Mobile',
            items: [for (final option in StudioLivePreview.devices) DropdownMenuItem(value: option, child: Text(option))],
            onChanged: (value) => setState(() => previewDevice = value)),
          if (d.screens.isEmpty) const Padding(padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No screens selected yet. Choose screens in Step 2.'))
          else DropdownButton<String>(key: const ValueKey('studio-preview-screen'),
            isExpanded: true, value: screen?.id,
            items: [for(final s in d.screens) DropdownMenuItem(value: s.id, child: Text(s.name, overflow: TextOverflow.ellipsis))],
            onChanged: (id) => setState(() => previewScreenId = id)),
          phone,
        ])
      : phone);
  });
}
