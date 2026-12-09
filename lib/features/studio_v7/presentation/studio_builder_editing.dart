part of 'studio_builder.dart';

extension _StudioBuilderEditing on _StudioBuilderPageState {
  bool _canEdit(StudioController c) =>
      mounted &&
      identical(studioFor(widget.projectId), c) &&
      !c.draft.approved &&
      !c.saving &&
      !nextBusy;

  Future<String?> _safeBuilderEdit(
    StudioController c, {
    required String title,
    String initial = '',
    String hint = '',
  }) async {
    if (!_canEdit(c)) return null;

    final draft = c.draft;
    final revision = c.localRevision;
    final projectId = widget.projectId;
    final step = widget.step;
    final currentSubstep = substep;

    String value = initial;

    final result = await showDialog<String>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(studioBuilderLabel(ctx, title)),
            content: SizedBox(
              width: 430,
              child: TextFormField(
                initialValue: initial,
                autofocus: true,
                onChanged: (text) => value = text,
                decoration: InputDecoration(hintText: studioBuilderLabel(ctx, hint)),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(studioBuilderLabel(ctx, 'Cancel')),
              ),
              FilledButton(
                onPressed: () {
                  final trimmed = value.trim();
                  if (trimmed.isNotEmpty) {
                    Navigator.pop(ctx, trimmed);
                  }
                },
                child: Text(studioBuilderLabel(ctx, 'Save')),
              ),
            ],
          ),
    );

    if (!mounted ||
        widget.projectId != projectId ||
        widget.step != step ||
        substep != currentSubstep ||
        !_canEdit(c) ||
        !identical(c.draft, draft) ||
        c.localRevision != revision) {
      return null;
    }

    return result;
  }

  bool _duplicateScreen(
    StudioDraft draft,
    String name, {
    StudioScreen? except,
  }) => draft.screens.any(
    (screen) =>
        !identical(screen, except) &&
        screen.name.trim().toLowerCase() == name.trim().toLowerCase(),
  );

  bool _duplicateFeature(StudioScreen screen, String name, {String? except}) =>
      screen.features.any(
        (feature) =>
            feature != except &&
            feature.trim().toLowerCase() == name.trim().toLowerCase(),
      );

  void _removeScreens(StudioDraft draft, Set<String> removed) {
    draft.screens.removeWhere((screen) => removed.contains(screen.id));

    draft.rules.removeWhere(
      (rule) =>
          removed.contains(rule.screenId) ||
          (rule.action == 'Navigate' && removed.contains(rule.target)),
    );

    draft.framePositions.removeWhere((id, value) => removed.contains(id));
    draft.screenStates.removeWhere((id, value) => removed.contains(id));

    if (removed.contains(draft.selectedScreenId)) {
      draft.selectedScreenId =
          draft.screens.isEmpty ? '' : draft.screens.first.id;
    }
  }

  void _removeFeatureReferences(
    StudioDraft draft,
    StudioScreen screen,
    String feature,
  ) {
    screen.features.remove(feature);
    screen.elements.removeWhere((element) => element == feature);
    screen.properties.remove(feature);

    draft.rules.removeWhere(
      (rule) =>
          rule.screenId == screen.id &&
          (rule.source == feature ||
              ((rule.action == 'Show / hide' ||
                  rule.action == 'Enable / disable') &&
                rule.target == feature)),
    );

    screen.generated = false;
  }

  bool _featureReferenceCollision(
    StudioScreen screen,
    String oldName,
    String newName,
  ) {
    if (oldName == newName) return false;

    return screen.elements.contains(newName) ||
        screen.properties.containsKey(newName);
  }

  void _renameFeatureReferences(
    StudioDraft draft,
    StudioScreen screen,
    String oldName,
    String newName,
  ) {
    if (oldName == newName) return;

    final index = screen.features.indexOf(oldName);
    if (index < 0) return;

    screen.features[index] = newName;

    for (var i = 0; i < screen.elements.length; i++) {
      if (screen.elements[i] == oldName) {
        screen.elements[i] = newName;
      }
    }

    final properties = screen.properties.remove(oldName);

    if (properties != null) {
      screen.properties[newName] = properties;
    }

    for (final rule in draft.rules) {
      if (rule.screenId != screen.id) continue;
      if (rule.source == oldName) rule.source = newName;
      if ((rule.action == 'Show / hide' ||
              rule.action == 'Enable / disable') &&
          rule.target == oldName) {
        rule.target = newName;
      }
    }

    screen.generated = false;
  }
}
