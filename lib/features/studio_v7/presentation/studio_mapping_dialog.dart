import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';

/// Explicit human mapping; never infer or silently attach requirement IDs.
Future<List<Map<String, dynamic>>?> showStudioMappingDialog(
    BuildContext context, StudioDraft draft, List<({String id, String title})> requirements) {
  final features = [
    for (final screen in draft.screens)
      for (final feature in screen.features)
        (screenId: screen.id, screen: screen.name, feature: feature),
  ];
  final links = List.generate(features.length, (_) => <String>{});
  return showDialog<List<Map<String, dynamic>>>(context: context, builder: (ctx) =>
    StatefulBuilder(builder: (context, update) {
      final count = links.expand((ids) => ids).toSet().length;
      final ready = features.isNotEmpty && features.length <= 500 &&
        links.every((ids) => ids.isNotEmpty) && count <= 50;
      return AlertDialog(
        title: Text(uiText(context, 'Map Studio features to confirmed requirements', 'Studio அம்சங்களை உறுதிசெய்த தேவைகளுடன் இணைக்கவும்')),
        content: SizedBox(width: 640, child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: [
            Text(uiText(context, 'Choose at least one confirmed requirement per feature. This replaces the canonical design in the current editable draft, not an approved revision. Theme, custom assets and exact visual styling are not guaranteed by this structural mapping.', 'ஒவ்வொரு அம்சத்திற்கும் குறைந்தது ஒரு உறுதிசெய்த தேவையைத் தேர்ந்தெடுக்கவும். இது தற்போதைய திருத்தக்கூடிய வரைவின் அதிகாரப்பூர்வ வடிவமைப்பை மாற்றும்; அங்கீகரிக்கப்பட்ட பதிப்பை அல்ல. இந்த அமைப்பு இணைப்பு தோற்றம், தனிப்பயன் படங்கள் மற்றும் துல்லியமான காட்சிப் பாணியைப் பாதுகாக்கும் என உத்தரவாதமில்லை.')),
            const SizedBox(height: 12),
            if (requirements.isEmpty) Text(uiText(context, 'No confirmed requirements. Complete Source Review first.', 'உறுதிசெய்த தேவைகள் இல்லை. முதலில் மூல மதிப்பாய்வை முடிக்கவும்.')),
            if (features.isEmpty) Text(uiText(context, 'Add screens and features before mapping.', 'இணைப்பதற்கு முன் திரைகளையும் அம்சங்களையும் சேர்க்கவும்.')),
            Text(uiText(context, '$count / 50 distinct requirements selected', '$count / 50 தனித்துவமான தேவைகள் தேர்ந்தெடுக்கப்பட்டன')),
            for (var i = 0; i < features.length; i++)
              ExpansionTile(title: Text('${features[i].screen} — ${features[i].feature}'),
                subtitle: Text(uiText(context, '${links[i].length} selected', '${links[i].length} தேர்ந்தெடுக்கப்பட்டன')),
                children: [
                  for (final requirement in requirements)
                    CheckboxListTile(
                      value: links[i].contains(requirement.id),
                      title: Text(requirement.title),
                      onChanged: (selected) => update(() {
                        if (selected == true) {
                          links[i].add(requirement.id);
                        } else {
                          links[i].remove(requirement.id);
                        }
                      })),
                ]),
          ],
        ))),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(uiText(context, 'Cancel', 'ரத்து செய்'))),
          FilledButton(onPressed: ready ? () => Navigator.pop(ctx, [
            for (var i = 0; i < features.length; i++)
              <String, dynamic>{'screenId': features[i].screenId, 'feature': features[i].feature,
                'requirementIds': links[i].toList()},
          ]) : null, child: Text(uiText(context, 'Map and save Blueprint', 'வடிவமைப்பு வரைவை இணைத்துச் சேமி'))),
        ],
      );
    }));
}
