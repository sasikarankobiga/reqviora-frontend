import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';

Future<void> openStudioProjectDialog(BuildContext context, WidgetRef ref) async {
  await showDialog<void>(context:context,barrierDismissible:false,builder:(ctx)=>const StudioProjectSetupDialog());
}

class StudioProjectSetupDialog extends ConsumerStatefulWidget {
  const StudioProjectSetupDialog({super.key});
  @override
  ConsumerState<StudioProjectSetupDialog> createState()=>_StudioProjectSetupDialogState();
}
class _StudioProjectSetupDialogState extends ConsumerState<StudioProjectSetupDialog> {
  final name=TextEditingController();
  final description=TextEditingController();
  final form=GlobalKey<FormState>();
  String category='Education';
  String target='Mobile';
  String webStack='Default (recommended)';
  String purpose='UI/UX Design';
  String? error;
  bool busy=false;
  @override
  void dispose(){name.dispose();description.dispose();super.dispose();}
  Future<void> create() async {
    if(busy||!(form.currentState?.validate()??false))return;
    setState((){busy=true;error=null;});
    try{
      final project=await ref.read(projectsRepositoryProvider).create(
        name:name.text.trim(),description:description.text.trim(),category:category,designTargets:[target.toLowerCase()],
      );
      ref.invalidate(projectsProvider);
      final controller=studioFor(project.id);
      await controller.load(ref.read(apiClientProvider));
      controller.seed(name:project.name,category:category,target:target,webStack:webStack);
      controller.change(()=>controller.draft.idea=description.text.trim());
      await controller.save(ref.read(apiClientProvider));
      if(!mounted)return;
      final router=GoRouter.of(context);
      Navigator.pop(context);
      router.go('/projects/${project.id}/studio/input');
    }catch(e){if(mounted)setState(()=>error='Project creation failed: $e');}
    finally{if(mounted)setState(()=>busy=false);}
  }
  @override
  Widget build(BuildContext context)=>Dialog(
    insetPadding:const EdgeInsets.all(18),shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22)),
    child:ConstrainedBox(constraints:const BoxConstraints(maxWidth:560,maxHeight:800),child:SingleChildScrollView(padding:const EdgeInsets.all(27),child:Form(key:form,child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
      Row(children:[const CircleAvatar(backgroundColor:Color(0xFFF1EDFF),child:Icon(Icons.add_rounded,color:violet)),const SizedBox(width:11),const Expanded(child:Text('Create your project',style:TextStyle(fontWeight:FontWeight.w900,fontSize:23,color:ink))),IconButton(onPressed:busy?null:()=>Navigator.pop(context),icon:const Icon(Icons.close_rounded))]),
      const SizedBox(height:5),const Text('Tell us what you want to design. You can change these later.',style:TextStyle(color:muted,fontSize:13)),
      const SizedBox(height:23),
      TextFormField(key:const ValueKey('v7-project-name'),controller:name,autofocus:true,decoration:const InputDecoration(labelText:'Project name *',hintText:'e.g. School Library Portal'),validator:(v)=>(v??'').trim().length<2?'Enter at least two characters':null),
      const SizedBox(height:12),
      TextFormField(controller:description,maxLines:2,decoration:const InputDecoration(labelText:'Describe your idea (optional)',hintText:'What is this app for?')),
      const SizedBox(height:14),
      const Text('What do you want to create?',style:TextStyle(color:ink,fontWeight:FontWeight.w800)),
      const SizedBox(height:8),
      Wrap(spacing:9,runSpacing:9,children:[
        ChoiceChip(label:const Text('UI / UX design'),selected:purpose=='UI/UX Design',onSelected:(_)=>setState(()=>purpose='UI/UX Design'),avatar:const Icon(Icons.draw_outlined,size:17)),
        Tooltip(message:'Backend generation is not available. No server code or endpoints will be generated.',child:const ChoiceChip(label:Text('Backend  ·  Unavailable'),selected:false,onSelected:null,avatar:Icon(Icons.lock_outline,size:16))),
      ]),
      const SizedBox(height:13),
      DropdownButtonFormField<String>(initialValue:category,isExpanded:true,decoration:const InputDecoration(labelText:'Project category'),items:[for(final c in categories)DropdownMenuItem(value:c,child:Text(c))],onChanged:(v)=>setState(()=>category=v??category)),
      const SizedBox(height:13),
      const Text('Design target',style:TextStyle(color:ink,fontWeight:FontWeight.w800)),const SizedBox(height:7),
      Wrap(spacing:8,runSpacing:8,children:[
        for(final v in <(String,IconData)>[('Mobile',Icons.smartphone_rounded),('Web',Icons.language_rounded),('Desktop',Icons.desktop_windows_outlined)])
        ChoiceChip(label:Text(v.$1),avatar:Icon(v.$2,size:17),selected:target==v.$1,onSelected:(_)=>setState(()=>target=v.$1)),
      ]),
      if(target=='Web') ...[
        const SizedBox(height:13),
        DropdownButtonFormField<String>(initialValue:webStack,isExpanded:true,decoration:const InputDecoration(labelText:'Preferred web technology',helperText:'Not sure? Keep Default — the design is framework-neutral.'),items:[for(final t in ['Default (recommended)','HTML / CSS / JavaScript','Angular','React','Vue','Flutter Web'])DropdownMenuItem(value:t,child:Text(t))],onChanged:(v)=>setState(()=>webStack=v??webStack)),
      ],
      if(error!=null)...[const SizedBox(height:14),Text(error!,style:const TextStyle(color:Colors.red,fontSize:12))],
      const SizedBox(height:22),Row(children:[TextButton(onPressed:busy?null:()=>Navigator.pop(context),child:const Text('Cancel')),const Spacer(),FilledButton.icon(key:const ValueKey('v7-create-project'),onPressed:busy?null:create,icon:busy?const SizedBox(height:16,width:16,child:CircularProgressIndicator(strokeWidth:2,color:Colors.white)):const Icon(Icons.arrow_forward_rounded),label:Text(busy?'Creating…':'Create & continue'))]),
    ])))),
  );
}

class StudioCreateProjectPage extends StatelessWidget {
  const StudioCreateProjectPage({super.key});
  @override
  Widget build(BuildContext context)=>Scaffold(backgroundColor:canvas,appBar:AppBar(title:const Text('Create Project')),body:const Center(child:StudioProjectSetupDialog()));
}
