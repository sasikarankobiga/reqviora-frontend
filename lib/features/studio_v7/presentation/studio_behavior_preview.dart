import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';

/// Transient interaction simulation: does not alter the approved design or execute transactions.
class StudioBehaviorPreview {
  final Map<String,String> states={};
  final Map<String,Set<String>> hidden={},disabled={};
  void reset(){states.clear();hidden.clear();disabled.clear();}
  void run(BuildContext context,StudioDraft d,StudioScreen screen,String element,{required void Function(String) onNavigate,required VoidCallback onChanged}){
    if(disabled[screen.id]?.contains(element)==true)return;
    final matching=d.rules.where((r)=>r.screenId==screen.id&&(r.source==element||(r.source.toLowerCase()=='primary button'&&element.toLowerCase().contains('button')))).toList();
    if(matching.isEmpty){ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(uiText(context, 'No behavior configured for this component.', 'இந்தக் கூறுக்கு எந்தச் செயலும் அமைக்கப்படவில்லை.'))));return;}
    // Keep navigation and component behavior distinct; show feedback before selecting destination.
    final behavior=matching.where((r)=>r.action!='Navigate').firstOrNull;
    final navigation=matching.where((r)=>r.action=='Navigate').firstOrNull;
    if(behavior!=null){
      final message=behavior.message;
      switch(behavior.action){
        case 'Popup':
          showDialog<void>(context:context,builder:(ctx)=>AlertDialog(title:Text(screen.name),content:Text(message),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(uiText(ctx, 'Close', 'மூடு')))]));
          break;
        case 'Toast': ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));break;
        case 'Validation': states[screen.id]='Error';ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message)));break;
        case 'Loading': states[screen.id]='Loading';break;
        case 'Show / hide':
          final set=hidden.putIfAbsent(screen.id,()=>{});final target=behavior.target.isEmpty?element:behavior.target;
          if(!set.add(target))set.remove(target);break;
        case 'Enable / disable':
          final set=disabled.putIfAbsent(screen.id,()=>{});final target=behavior.target.isEmpty?element:behavior.target;
          if(!set.add(target))set.remove(target);break;
      }
      onChanged();
    }
    if(navigation!=null&&behavior?.action!='Validation'&&behavior?.action!='Loading')onNavigate(navigation.target);
  }
}
