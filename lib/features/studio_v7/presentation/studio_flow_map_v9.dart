import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';

/// Diagram uses confirmed routes only; it never invents links.
class StudioFlowMapV9 extends StatelessWidget {
  const StudioFlowMapV9({super.key, required this.draft});
  final StudioDraft draft;

  @override
  Widget build(BuildContext context) {
    final routes = draft.rules.where((r) => r.action == 'Navigate').toList();
    final byId = {for(final s in draft.screens) s.id:s.name};
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFFF8F6FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6DFFB))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
        const Text('Current user journey', style: TextStyle(color: ink,
          fontSize: 12, fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        if (draft.screens.isEmpty)
          const Text('Choose screens in Step 2 to build a flow.',
            style:TextStyle(color:muted,fontSize:12)),
        if (draft.screens.isNotEmpty)
          Wrap(spacing:8,runSpacing:8,children: [
            for (final screen in draft.screens.take(12))
              Container(padding: const EdgeInsets.symmetric(horizontal:12,vertical:10),
                decoration:BoxDecoration(color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border:Border.all(color: const Color(0xFFDCD0FA))),
                child:Row(mainAxisSize:MainAxisSize.min,children:[
                  const Icon(Icons.web_asset_outlined,size:16,color:violet),
                  const SizedBox(width:7),Text(screen.name,
                    style:const TextStyle(fontSize:11,color:ink,
                      fontWeight:FontWeight.w700)),
                ])),
          ]),
        const Divider(height:23),
        if (routes.isEmpty)
          const Text('No connections yet. Use Add Navigation Action to connect screens.',
            style:TextStyle(color:muted,fontSize:11)),
        for(final rule in routes.take(12)) Padding(
          padding:const EdgeInsets.only(bottom:9),child:Row(children:[
            Flexible(child:Text(byId[rule.screenId] ?? 'Missing source',
              overflow:TextOverflow.ellipsis,
              style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700))),
            const Padding(padding:EdgeInsets.symmetric(horizontal:9),
              child:Icon(Icons.arrow_forward,color:violet,size:18)),
            Flexible(child:Text(byId[rule.target] ?? 'Missing destination',
              overflow:TextOverflow.ellipsis,
              style:const TextStyle(fontSize:11,fontWeight:FontWeight.w700))),
          ])),
      ]),
    );
  }
}
