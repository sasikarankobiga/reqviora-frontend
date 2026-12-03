import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_behavior_preview.dart';
class StudioLivePreview extends StatefulWidget {
  const StudioLivePreview({super.key,required this.controller,this.compact=false,this.interactive=false});
  final StudioController controller;
  final bool compact,interactive;
  static const devices=['Mobile','Web','Desktop'];
  static const states=['Default','Loading','Success','Error','Empty','Disabled'];
  @override State<StudioLivePreview> createState()=>_StudioLivePreviewState();
}
class _StudioLivePreviewState extends State<StudioLivePreview>{
  final simulation=StudioBehaviorPreview();
  String? lastScreen,lastState;
  @override Widget build(BuildContext context)=>AnimatedBuilder(animation:widget.controller,builder:(context,_){
    final d=widget.controller.draft;
    final screen=d.screens.where((s)=>s.id==d.selectedScreenId).firstOrNull??d.screens.firstOrNull;
    final configured=d.screenStates[screen?.id]??'Default';
    if(lastScreen!=screen?.id||lastState!=configured){simulation.reset();lastScreen=screen?.id;lastState=configured;}
    final state=widget.interactive?(simulation.states[screen?.id]??configured):'Default';
    return studioCard(padding:const EdgeInsets.all(10),child:Center(child:FittedBox(fit:BoxFit.scaleDown,child:PreviewPhone(draft:d,screen:screen,device:d.target,wide:d.target!='Mobile',state:state,
      hiddenElements:simulation.hidden[screen?.id]??const <String>{},disabledElements:simulation.disabled[screen?.id]??const <String>{},
      onElementTap:!widget.interactive||screen==null?null:(element)=>simulation.run(context,d,screen,element,onNavigate:(_){},onChanged:()=>setState((){}))))));
  });
}
