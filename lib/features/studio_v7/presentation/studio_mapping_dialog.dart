import 'package:flutter/material.dart';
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
        title: const Text('Map Studio features to confirmed requirements'),
        content: SizedBox(width: 640, child: SingleChildScrollView(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Choose at least one confirmed requirement per feature. This replaces the canonical design in the current editable draft, not an approved revision. Theme, custom assets and exact visual styling are not guaranteed by this structural mapping.'),
            const SizedBox(height: 12),
            if (requirements.isEmpty) const Text('No confirmed requirements. Complete Source Review first.'),
            if (features.isEmpty) const Text('Add screens and features before mapping.'),
            Text('$count / 50 distinct requirements selected'),
            for (var i = 0; i < features.length; i++)
              ExpansionTile(title: Text('${features[i].screen} — ${features[i].feature}'),
                subtitle: Text('${links[i].length} selected'),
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: ready ? () => Navigator.pop(ctx, [
            for (var i = 0; i < features.length; i++)
              <String, dynamic>{'screenId': features[i].screenId, 'feature': features[i].feature,
                'requirementIds': links[i].toList()},
          ]) : null, child: const Text('Map and save Blueprint')),
        ],
      );
    }));
}
