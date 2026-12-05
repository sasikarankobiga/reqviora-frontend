part of 'studio_builder.dart';

extension _StudioBuilderKits on _StudioBuilderPageState {
  Future<void> applyStarterTemplate(StudioController c, String size) async {
    final d = c.draft;
    final revision = c.localRevision;
    final projectId = widget.projectId;
    if (d.approved || c.saving || nextBusy) {
      return;
    }
    if (d.screens.isNotEmpty) {
      final confirmed = await confirmAction(
        context,
        studioBuilderLabel(context, 'Replace selected screens?'),
        studioBuilderLabel(context, 'Applying a template replaces current screens and navigation rules. Create a local snapshot first if you want to keep this version.'),
      );
      if (!confirmed || !mounted) {
        return;
      }
    }
    if (!mounted ||
        widget.projectId != projectId ||
        !_canEdit(c) ||
        !identical(c.draft, d) ||
        c.localRevision != revision ||
        d.approved ||
        c.saving ||
        nextBusy) {
      return;
    }
    final all = suggestScreensForDraft(d);
    final count =
        size == 'Starter'
            ? 4
            : size == 'Standard'
            ? 6
            : all.length;
    update(c, () {
      d.screens.clear();
      d.rules.clear();
      d.framePositions.clear();
      d.screenStates.clear();
      d.selectedScreenId = '';
      d.screenSuggestionsShown = true;
      for (final name in all.take(count)) {
        d.screens.add(
          StudioScreen(id: c.newId(), name: name, features: <String>[]),
        );
      }
    });
    _refreshBuilder(() => templateChoice = size);
  }

  Future<void> _viewKit(StudioController c, String size) async {
    final originalDraft = c.draft;
    final revision = c.localRevision;
    final projectId = widget.projectId;
    final list = suggestScreensForDraft(c.draft);
    final count =
        size == 'Starter'
            ? 4
            : size == 'Standard'
            ? 6
            : list.length;
    await showDialog<void>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(uiText(ctx, '$size · Template contents', '${studioBuilderLabel(ctx, size)} · வார்ப்புரு உள்ளடக்கம்')),
            content: SizedBox(
              width: 430,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(studioBuilderLabel(ctx, templateDescriptions[size] ?? '')),
                    const SizedBox(height: 12),
                    for (final name in list.take(count))
                      ListTile(
                        title: Text(name),
                        subtitle: Text(
                          suggestFeaturesForDraft(
                            c.draft,
                            name,
                          ).take(4).join(', '),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(studioBuilderLabel(ctx, 'Close')),
              ),
              FilledButton(
                onPressed:
                    !_canEdit(c)
                        ? null
                        : () {
                          Navigator.pop(ctx);
                          if (!mounted ||
                              widget.projectId != projectId ||
                              !_canEdit(c) ||
                              !identical(c.draft, originalDraft) ||
                              c.localRevision != revision ||
                              c.draft.approved ||
                              c.saving) {
                            return;
                          }
                          applyStarterTemplate(c, size);
                        },
                child: Text(studioBuilderLabel(ctx, 'Apply template')),
              ),
            ],
          ),
    );
  }

  Widget _templateChoices(StudioController c) {
    return studioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            studioBuilderLabel(context, 'Start from a screen kit'),
            subtitle:
                studioBuilderLabel(context, 'Choose a starting size for your selected industry. Every suggested screen and feature remains editable.'),
          ),
          const SizedBox(height: 13),
          LayoutBuilder(
            builder:
                (context, box) => Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final t in <(String, String, IconData)>[
                      (
                        'Starter',
                        templateDescriptions['Starter']!,
                        Icons.bolt_outlined,
                      ),
                      (
                        'Standard',
                        templateDescriptions['Standard']!,
                        Icons.view_quilt_outlined,
                      ),
                      (
                        'Complete',
                        templateDescriptions['Complete']!,
                        Icons.layers_outlined,
                      ),
                    ])
                      SizedBox(
                        width:
                            box.maxWidth >= 670
                                ? (box.maxWidth - 24) / 3
                                : box.maxWidth,
                        child: InkWell(
                          onTap:
                              !_canEdit(c)
                                  ? null
                                  : () => applyStarterTemplate(c, t.$1),
                          borderRadius: BorderRadius.circular(12),
                          child: Container(
                            padding: const EdgeInsets.all(13),
                            decoration: BoxDecoration(
                              color:
                                  templateChoice == t.$1
                                      ? const Color(0xFFF6F3FF)
                                      : Colors.white,
                              border: Border.all(
                                color: templateChoice == t.$1 ? violet : border,
                              ),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                Icon(t.$3, color: violet, size: 21),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        studioBuilderLabel(context, t.$1),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 12,
                                          color: ink,
                                        ),
                                      ),
                                      Text(
                                        studioBuilderLabel(context, t.$2),
                                        style: const TextStyle(
                                          color: muted,
                                          fontSize: 10,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: studioBuilderLabel(context, 'View details'),
                                  icon: const Icon(
                                    Icons.info_outline,
                                    size: 18,
                                  ),
                                  onPressed: () => _viewKit(c, t.$1),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
          ),
        ],
      ),
    );
  }
}
