import 'studio_models.dart';

/// One layer per confirmed feature, with stable labels for route bindings.
String studioKindForFeature(String feature) {
  final f = feature.toLowerCase();
  if (f.contains('search')) return 'Search';
  if (f.contains('password') && f.contains('field') ||
      f.contains('email') ||
      f.contains('input') ||
      f.contains('form') ||
      f.contains('field')) {
    return 'Input';
  }
  if (f.contains('button') ||
      f.contains('action') ||
      f.contains('link') ||
      f.contains('save') ||
      f.contains('confirm')) {
    return 'Button';
  }
  if (f.contains('image') ||
      f.contains('photo') ||
      f.contains('illustration')) {
    return 'Image';
  }
  if (f.contains('tab') || f.contains('navigation')) return 'Tabs';
  if (f.contains('chart') || f.contains('report')) return 'Chart';
  if (f.contains('checkbox')) return 'Checkbox';
  if (f.contains('toggle')) return 'Toggle';
  if (f.contains('dropdown') || f.contains('selection')) return 'Dropdown';
  if (f.contains('modal') || f.contains('popup')) return 'Modal';
  if (f.contains('toast') || f.contains('message')) return 'Toast';
  if (f.contains('header') || f.contains('title')) return 'Header';
  return 'Card';
}

/// Creates confirmed feature layers.
///
/// Existing layout preservation is opt-in for callers that are
/// updating an already customized screen.
void seedStudioLayout(StudioScreen s, {bool preserveExisting = false}) {
  final features =
      s.features
          .map((feature) => feature.trim())
          .where((feature) => feature.isNotEmpty)
          .toSet();

  final elements =
      <String>{if (preserveExisting) ...s.elements, ...features}.toList();

  if (elements.isEmpty) {
    elements.add('Header');
  }

  final previous = Map<String, Map<String, dynamic>>.from(s.properties);

  s.elements = elements;

  s.properties = {
    for (final name in elements)
      name: {'kind': studioKindForFeature(name), ...?previous[name]},
  };

  s.generated = true;
}
