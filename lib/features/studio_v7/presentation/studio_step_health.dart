import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_builder_labels.dart';

class StudioStepHealth extends StatelessWidget {
  const StudioStepHealth({
    super.key,
    required this.controller,
    required this.step,
  });
  final StudioController controller;
  final int step;

  @override
  Widget build(BuildContext context) {
    final d = controller.draft;
    final checks = <(String, bool)>[
      ('Project name added', d.name.trim().isNotEmpty),
      ('Purpose / requirements defined', d.idea.trim().isNotEmpty),
      (
        'Target audience selected',
        d.audiences.isNotEmpty || d.audience.isNotEmpty,
      ),
      if (step > 1) ('Screens selected', d.screens.isNotEmpty),
      if (step > 1)
        (
          'Each screen has features',
          d.screens.isNotEmpty && d.screens.every((s) => s.features.isNotEmpty),
        ),
      if (step >= 3) ('Theme palette selected', d.primaryColor != 0),
      if (step >= 4)
        (
          'Brand identity selected',
          d.logoPreset.isNotEmpty || d.logoData != null,
        ),
      if (step >= 5) ('Component pack selected', d.componentPack.isNotEmpty),
      if (step >= 6)
        (
          'Navigation destinations valid',
          d.rules
              .where((r) => r.action == 'Navigate')
              .every((r) => d.screens.any((s) => s.id == r.target)),
        ),
      if (step > 6)
        ('Design screens configured', d.screens.any((s) => s.generated)),
    ];
    return studioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.assignment_turned_in_outlined, color: violet),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  studioBuilderLabel(context, 'Project Setup Health'),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                    fontSize: 14,
                  ),
                ),
              ),
              studioTag(studioStepProgress(context, step)),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            studioBuilderLabel(
              context,
              'Live checks based on your current project settings.',
            ),
            style: const TextStyle(color: muted, fontSize: 11),
          ),
          const SizedBox(height: 13),
          for (final (label, complete) in checks)
            Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: Semantics(
                container: true,
                label: studioBuilderLabel(context, label),
                value:
                    complete
                        ? uiText(context, 'Complete', 'முடிந்தது')
                        : uiText(context, 'Incomplete', 'முடிவடையவில்லை'),
                excludeSemantics: true,
                child: Row(
                  children: [
                    Icon(
                      complete
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked,
                      size: 19,
                      color: complete ? const Color(0xFF0BA878) : muted,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        studioBuilderLabel(context, label),
                        style: const TextStyle(fontSize: 11.5, color: ink),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
