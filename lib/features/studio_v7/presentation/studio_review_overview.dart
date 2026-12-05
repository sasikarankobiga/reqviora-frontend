import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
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
      (Icons.web_asset_outlined, uiText(context, 'Total Screens', 'மொத்தத் திரைகள்'), '${draft.screens.length}'),
      (Icons.account_tree_outlined, uiText(context, 'User Flows', 'பயனர் வழித்தடங்கள்'),
        '${draft.rules.where((r) => r.action == 'Navigate').length}'),
      (Icons.people_outline, uiText(context, 'Audiences', 'பயனர் குழுக்கள்'), '${draft.audiences.length}'),
      (Icons.layers_outlined, uiText(context, 'Components', 'கூறுகள்'),
        '${draft.screens.fold<int>(0,(count,s)=>count+s.elements.length)}'),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [Text(uiText(context, 'Review Summary', 'மதிப்பாய்வுச் சுருக்கம்'),
          style:TextStyle(fontSize:17,fontWeight:FontWeight.w900,color:ink)),
          studioTag(draft.validate().isEmpty ? uiText(context, 'Draft checks passed', 'வரைவு சரிபார்ப்பு வெற்றி') : uiText(context, 'Needs review', 'மதிப்பாய்வு தேவை'),
            tint:draft.validate().isEmpty?const Color(0xFF12966F):const Color(0xFFB36B1E))]),
        const SizedBox(height:7),
        Text(uiText(context, 'Current project coverage. These are live values, not sample statistics.', 'தற்போதைய திட்டத்தின் உண்மையான அளவீடுகள். இவை மாதிரிப் புள்ளிவிவரங்கள் அல்ல.'),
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
        Text(uiText(context, 'Validation', 'சரிபார்ப்பு'),style:TextStyle(fontSize:15,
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
            Text(uiText(context, '${quality.blocking} blocking issues', '${quality.blocking} தடுக்கும் சிக்கல்கள்'),
              style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
            const SizedBox(height:7),
            Text(uiText(context, '${quality.advisories} advisory warnings', '${quality.advisories} பரிந்துரை எச்சரிக்கைகள்'),
              style:const TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
            const SizedBox(height:7),
            Text(uiText(context, '${draft.validate().length} current configuration checks', '${draft.validate().length} தற்போதைய அமைப்புச் சரிபார்ப்புகள்'),
              style:const TextStyle(color:muted,fontSize:11)),
          ])),
        ]),
      ])),
    ]);
  }
}
