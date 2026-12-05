void validateStudioBlueprintLinks(List<Map<String, dynamic>> links) {
  if (links.isEmpty || links.length > 500) {
    throw ArgumentError('Provide between 1 and 500 feature mappings.');
  }

  final seenFeatures = <(String, String)>{};
  final allRequirements = <String>{};

  for (final link in links) {
    final screen = link['screenId'];
    final feature = link['feature'];
    final requirements = link['requirementIds'];

    if (screen is! String ||
        screen.trim().isEmpty ||
        feature is! String ||
        feature.trim().isEmpty) {
      throw ArgumentError('Every mapping needs a screen and feature.');
    }

    if (!seenFeatures.add((screen, feature))) {
      throw ArgumentError('Duplicate screen and feature mapping.');
    }

    if (requirements is! List ||
        requirements.isEmpty ||
        requirements.length > 50) {
      throw ArgumentError(
        'Every feature needs between 1 and 50 requirement IDs.',
      );
    }

    final current = <String>{};

    for (final id in requirements) {
      if (id is! String ||
          id.trim().isEmpty ||
          id.length > 100 ||
          !current.add(id)) {
        throw ArgumentError('Invalid or duplicate requirement ID.');
      }

      allRequirements.add(id);
    }
  }

  if (allRequirements.length > 50) {
    throw ArgumentError(
      'Select no more than 50 distinct confirmed requirements.',
    );
  }
}
