part of 'studio_models.dart';

extension _StudioModelValidation on StudioDraft {
  List<String> _validateExisting() {
    final issues = <String>[];
    if (name.trim().length < 2) {
      issues.add('Project name must contain at least two characters.');
    }
    if (idea.trim().isEmpty) issues.add('Input Studio description is missing.');
    if (audiences.isEmpty && audience.trim().isEmpty) {
      issues.add('Define the target audience.');
    }
    if (screens.isEmpty) issues.add('Select at least one screen.');
    if (screens.any((s) => s.features.isEmpty)) {
      issues.add('Every screen needs at least one confirmed feature.');
    }
    if (screens.any((s) => s.elements.isEmpty)) {
      issues.add('Every screen needs at least one UI component.');
    }
    if (screens.length > 1 && rules.isEmpty) {
      issues.add('Define at least one interaction between screens.');
    }
    final ids = screens.map((e) => e.id).toSet();
    final routeKeys = <String>{};
    for (final r in rules) {
      if (!routeKeys.add(
        '${r.screenId}|${r.source}|${r.action == 'Navigate' ? 'route' : 'behavior'}',
      )) {
        issues.add('Duplicate or conflicting action for ${r.source}.');
      }
      if (!ids.contains(r.screenId)) {
        issues.add('Interaction has a missing source screen.');
      }
      if (r.action == 'Navigate' && !ids.contains(r.target)) {
        issues.add('Navigation target is missing for ${r.source}.');
      }
      if (r.action == 'Popup' && r.message.trim().isEmpty) {
        issues.add('Popup text is missing for ${r.source}.');
      }
    }
    return issues.toSet().toList();
  }

  List<String> _validateStructure() {
    final issues = <String>{..._validateExisting()};
    final byId = <String, StudioScreen>{};

    for (final screen in screens) {
      if (screen.id.trim().isEmpty) {
        issues.add('A screen has no valid identity.');
      } else if (byId.containsKey(screen.id)) {
        issues.add('Duplicate screen identity: ${screen.id}.');
      } else {
        byId[screen.id] = screen;
      }

      if (screen.name.trim().isEmpty) {
        issues.add('Every screen needs a name.');
      }

      if (screen.features.any((value) => value.trim().isEmpty)) {
        issues.add('${screen.name}: Empty feature name.');
      }

      final featureNames =
          screen.features.map((value) => value.trim().toLowerCase()).toList();

      if (featureNames.toSet().length != featureNames.length) {
        issues.add('${screen.name}: Duplicate feature name.');
      }

      if (screen.elements.any((value) => value.trim().isEmpty)) {
        issues.add('${screen.name}: Empty component name.');
      }

      if (screen.elements.toSet().length != screen.elements.length) {
        issues.add('${screen.name}: Duplicate component identity.');
      }
    }

    for (final rule in rules) {
      final screen = byId[rule.screenId];

      if (rule.source.trim().isEmpty) {
        issues.add('Interaction has an empty source component.');
        continue;
      }

      if (screen != null &&
          !screen.elements.contains(rule.source) &&
          !screen.features.contains(rule.source)) {
        issues.add(
          '${screen.name}: Interaction source is missing: ${rule.source}.',
        );
      }
      // Empty legacy targets mean the source component itself.
      if (screen != null &&
          (rule.action == 'Show / hide' ||
              rule.action == 'Enable / disable') &&
          rule.target.isNotEmpty &&
          !screen.elements.contains(rule.target) &&
          !screen.features.contains(rule.target)) {
        issues.add(
          '${screen.name}: Behavior target is missing: ${rule.target}.',
        );
      }
    }

    return issues.toList();
  }
}
