import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/app_config.dart';
import '../../projects/application/projects_providers.dart';
import '../../background_jobs/data/repositories/ai_job_repository.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';

/// Existing /api/ai/jobs contract, never mock completions.
/// Returned text is reviewed; it is not silently applied to confirmed designs.
class StudioAiPrompt extends ConsumerStatefulWidget {
  const StudioAiPrompt({super.key,required this.controller});
  final StudioController controller;
  @override
  ConsumerState<StudioAiPrompt> createState()=>_StudioAiPromptState();
}
class _StudioAiPromptState extends ConsumerState<StudioAiPrompt> {
  bool consent=false,busy=false;
  String? status;
  @override
  Widget build(BuildContext context){
    final c=widget.controller,d=c.draft;
    return studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      heading('AI prompt & human review',subtitle:'Project context is included in requests to the existing AI jobs integration. AI never auto-approves changes.'),
      const SizedBox(height:10),
      TextFormField(key:ValueKey('prompt-${c.projectId}'),initialValue:d.aiPrompt,maxLines:3,
        decoration:const InputDecoration(labelText:'Describe screens, features or design improvements',hintText:'e.g. Suggest an onboarding screen and a progress tracker'),
        onChanged:(v)=>c.change(()=>d.aiPrompt=v)),
      CheckboxListTile(contentPadding:EdgeInsets.zero,value:consent,title:const Text('I consent to sending the prompt and project context to the configured AI provider.'),onChanged:(v)=>setState(()=>consent=v??false)),
      Row(children:[FilledButton.icon(onPressed:isLocalDemo||busy||!consent||d.aiPrompt.trim().isEmpty?null:_submit,
        icon:Icon(busy?Icons.hourglass_top:Icons.auto_awesome,size:18),label:Text(busy?'Waiting for provider…':'Request AI suggestions')),
        const SizedBox(width:9),if(isLocalDemo)const Expanded(child:Text('AI suggestions need a connected provider. Manual editing is available.',style:TextStyle(fontSize:11,color:muted)))]),
      if(status!=null)Padding(padding:const EdgeInsets.only(top:9),child:Text(status!,style:const TextStyle(fontSize:11,color:muted))),
      const SizedBox(height:11),
      for(final item in d.aiSuggestions.where((s)=>s['status']=='pending'))
        Padding(padding:const EdgeInsets.only(bottom:8),child:studioCard(padding:const EdgeInsets.all(10),color:const Color(0xFFFAF9FF),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text('${item['kind']??'requirement'}: ${item['title']??''}',style:const TextStyle(fontWeight:FontWeight.w600,fontSize:12)),
          const SizedBox(height:8),Wrap(spacing:7,children:[
            TextButton(onPressed:()=>_accept(item),child:const Text('Accept')),
            TextButton(onPressed:()async{final value=await editText(context,title:'Edit suggestion',initial:item['title']??'',lines:3);if(value!=null)c.change(()=>item['title']=value);},child:const Text('Edit')),
            TextButton(onPressed:()=>c.change(()=>item['status']='rejected'),child:const Text('Reject')),
          ]),
        ]))),
    ]));
  }

  Future<void> _submit()async{
    final c=widget.controller,d=c.draft;
    setState((){busy=true;status='Sending authenticated request…';});
    try{
      final repo=AiJobRepository(ref.read(apiClientProvider));
      final prompt='Project: ${d.name}\nCategory: ${d.category}\nAudience: ${d.audiences.join(', ')}\nRequirements: ${d.idea}\nConfirmed screens/features: ${d.screens.map((s)=>'${s.name}: ${s.features.join(', ')}').join('; ')}\nRequest: ${d.aiPrompt}\nReturn suggestions as JSON array [{"kind":"screen|feature|requirement","title":"..."}]. Do not change confirmed work.';
      final job=await repo.submit(prompt);
      if(!mounted)return;
      setState(()=>status='AI job submitted; waiting for result…');
      final result=await repo.poll(job.id,maxAttempts:45,isCancelled:()=>!mounted);
      if(!mounted)return;
      if(result.result==null){setState(()=>status=result.failureMessage??'Provider has not returned suggestions.');return;}
      dynamic parsed;
      try{parsed=jsonDecode(result.result!);}catch(_){parsed=null;}
      if(parsed is! List){setState(()=>status='Provider returned unstructured output; no edits were applied. Response: ${result.result!.substring(0,result.result!.length.clamp(0,300).toInt())}');return;}
      final additions=<Map<String,String>>[];
      for(final item in parsed.take(15)){
        if(item is! Map)continue;
        final kind='${item['kind']??'requirement'}',title='${item['title']??''}'.trim();
        if(title.isEmpty||title.length>200||!['screen','feature','requirement'].contains(kind))continue;
        additions.add({'kind':kind,'title':title,'status':'pending'});
      }
      c.change(()=>d.aiSuggestions.addAll(additions));
      setState(()=>status='${additions.length} provider suggestions ready for manual review.');
    }catch(e){if(mounted)setState(()=>status='AI unavailable or request failed. No suggestion applied. $e');}
    finally{if(mounted)setState(()=>busy=false);}
  }

  void _accept(Map<String,String> item){
    final d=widget.controller.draft;
    widget.controller.change((){
      final kind=item['kind'],title=item['title']??'';
      if(kind=='screen'&&!d.screens.any((s)=>s.name==title)) {
        d.screens.add(StudioScreen(id:widget.controller.newId(),name:title,features:[]));
      } else if(kind=='feature'&&d.screens.isNotEmpty){final selected=d.screens.where((s)=>s.id==d.selectedScreenId).firstOrNull??d.screens.first;if(!selected.features.contains(title)){selected.features.add(title);selected.generated=false;}}
      else if(kind=='requirement') {
        d.idea='${d.idea}\n$title'.trim();
      }
      item['status']='accepted';
    });
  }
}
