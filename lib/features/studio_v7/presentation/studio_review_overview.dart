import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import '../domain/studio_quality.dart';
import 'studio_ui.dart';

class StudioReviewOverview extends StatelessWidget {
  const StudioReviewOverview({super.key, required this.draft});
  final StudioDraft draft;
  @override
  Widget build(BuildContext context) {
    final quality = StudioQuality.evaluate(draft);
    final metrics = <(IconData, String, String)>[
      (Icons.web_asset_outlined, 'Total Screens', '${draft.screens.length}'),
      (Icons.account_tree_outlined, 'User Flows',
        '${draft.rules.where((r) => r.action == 'Navigate').length}'),
      (Icons.people_outline, 'Audiences', '${draft.audiences.length}'),
      (Icons.layers_outlined, 'Components',
        '${draft.screens.fold<int>(0,(count,s)=>count+s.elements.length)}'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [const Text('Review Summary',
          style:TextStyle(fontSize:17,fontWeight:FontWeight.w900,color:ink)),
          studioTag(draft.validate().isEmpty ? 'Draft checks passed' : 'Needs review',
            tint:draft.validate().isEmpty?const Color(0xFF12966F):const Color(0xFFB36B1E))]),
        const SizedBox(height:7),
        const Text('Current project coverage. These are live values, not sample statistics.',
          style:TextStyle(color:muted,fontSize:11)),
        const SizedBox(height:14),
        LayoutBuilder(builder:(ctx,box) {
          final width=box.maxWidth>600?(box.maxWidth-36)/4:(box.maxWidth-12)/2;
          return Wrap(spacing:12,runSpacing:12,children:[
            for(final metric in metrics)
              SizedBox(width:width,child:Container(padding:const EdgeInsets.all(12),
                decoration:BoxDecoration(color:const Color(0xFFF6F3FF),
                  borderRadius:BorderRadius.circular(12)),
                child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
                  Icon(metric.$1,color:violet,size:19),
                  const SizedBox(height:8),
                  Text(metric.$3,style:const TextStyle(fontSize:24,
                    color:ink,fontWeight:FontWeight.w900)),
                  Text(metric.$2,style:const TextStyle(color:muted,fontSize:10)),
                ]))),
          ]);
        }),
      ])),
      const SizedBox(height:14),
      studioCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        const Text('Validation',style:TextStyle(fontSize:15,
          fontWeight:FontWeight.w800,color:ink)),
        const SizedBox(height:9),
        Row(children:[
          SizedBox(width:84,height:84,child:Stack(fit:StackFit.expand,children:[
            CircularProgressIndicator(value:quality.score/100,
              strokeWidth:9,color:violet,
              backgroundColor:const Color(0xFFEFEAFB)),
            Center(child:Text('${quality.score}',style:const TextStyle(
              fontSize:24,color:ink,fontWeight:FontWeight.w900))),
          ])),
          const SizedBox(width:20),
          Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
            Text('${quality.blocking} blocking issues',
              style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
            const SizedBox(height:7),
            Text('${quality.advisories} advisory warnings',
              style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
            const SizedBox(height:7),
            Text('${draft.validate().length} current configuration checks',
              style:const TextStyle(color:muted,fontSize:11)),
          ])),
        ]),
      ])),
    ]);
  }
}
