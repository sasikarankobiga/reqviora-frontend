import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/widgets.dart';
import '../../../l10n/language_settings.dart';
import '../../workspace/application/workspace_providers.dart';

class AcceptedRequirementsPanel extends ConsumerWidget {
  const AcceptedRequirementsPanel({super.key, required this.projectId});

  final String projectId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(workspaceProvider(projectId))
        .when(
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
          data: (workspace) {
            final accepted = workspace
                .items('candidates')
                .where((row) => row['status'] == 'accepted')
                .toList(growable: false);
            if (accepted.isEmpty) return const SizedBox.shrink();

            final sources = {
              for (final source in workspace.items('sources'))
                source['id']: source,
            };
            return Padding(
              padding: const EdgeInsets.only(top: 18),
              child: SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      uiText(
                        context,
                        'Accepted source requirements',
                        'ஏற்றுக்கொண்ட மூலத் தேவைகள்',
                      ),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      uiText(
                        context,
                        'Use these draft requirements when defining features. Official Blueprint approval requires server-confirmed requirements.',
                        'அம்சங்களை வரையறுக்க இந்த வரைவு தேவைகளைப் பயன்படுத்துங்கள். அதிகாரப்பூர்வ வடிவமைப்பு ஒப்புதலுக்குச் சேவையகம் உறுதிசெய்த தேவைகள் அவசியம்.',
                      ),
                    ),
                    for (final row in accepted)
                      _Requirement(
                        name: row['name']?.toString() ?? '',
                        description: row['description']?.toString() ?? '',
                        sourceLabel:
                            sources[row['sourceId']]?['label']?.toString(),
                        quote: row['sourceQuote']?.toString(),
                      ),
                    TextButton(
                      onPressed:
                          () => context.go('/projects/$projectId/review-input'),
                      child: Text(
                        uiText(
                          context,
                          'Open requirements review',
                          'தேவைகள் மதிப்பாய்வைத் திற',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
  }
}

class _Requirement extends StatelessWidget {
  const _Requirement({
    required this.name,
    required this.description,
    required this.sourceLabel,
    required this.quote,
  });

  final String name;
  final String description;
  final String? sourceLabel;
  final String? quote;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(name, style: theme.textTheme.titleSmall),
          if (description != name && description.isNotEmpty) Text(description),
          if (sourceLabel case final label?)
            Text(
              uiText(context, 'Evidence: $label', 'சான்று: $label'),
              style: theme.textTheme.bodySmall,
            ),
          if (quote case final original? when original.isNotEmpty)
            Text(original, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
