import 'studio_models.dart';

// Match the backend Stitch mapper's bounded, plain-text title and labels.
bool _validImportedText(String value, int maxLength) =>
    value.length <= maxLength &&
    !RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(value);

StudioScreen validateImportedStitchScreen(dynamic raw, String expectedId) {
  if (raw is! Map ||
      raw['id'] != expectedId ||
      !RegExp(r'^stitch-[a-f0-9]{24}$').hasMatch(expectedId) ||
      raw['generated'] != true ||
      raw['name'] is! String ||
      (raw['name'] as String).trim().isEmpty ||
      !_validImportedText(raw['name'] as String, 120) ||
      raw['elements'] is! List ||
      raw['features'] is! List ||
      raw['properties'] is! Map) {
    throw const FormatException('Invalid imported Stitch screen.');
  }

  final elements = raw['elements'] as List;
  final features = raw['features'] as List;
  final properties = raw['properties'] as Map;

  if (elements.isEmpty ||
      elements.length > 80 ||
      elements.any(
        (item) =>
            item is! String ||
            item.trim().isEmpty ||
            !_validImportedText(item, 120),
      ) ||
      elements.cast<String>().map((item) => item.trim().toLowerCase()).toSet().length !=
          elements.length ||
      features.length > 100 ||
      features.any((item) => item is! String)) {
    throw const FormatException('Invalid imported component list.');
  }

  final featureNames = <String>{};

  for (final feature in features.cast<String>()) {
    if (feature.trim().isEmpty ||
        !_validImportedText(feature, 200) ||
        !featureNames.add(feature.trim().toLowerCase())) {
      throw const FormatException('Invalid or duplicate imported feature.');
    }
  }

  if (properties.keys.any((key) => !elements.contains(key))) {
    throw const FormatException('Unexpected imported component property.');
  }

  for (final element in elements) {
    final property = properties[element];

    if (property is! Map ||
        property['kind'] is! String ||
        property['label'] is! String ||
        !_validImportedText(property['label'] as String, 160) ||
        property.keys.any((key) => key is! String) ||
        ![...componentKinds, 'Header'].contains(property['kind'])) {
      throw const FormatException('Unsupported imported component.');
    }
  }

  return StudioScreen.fromJson(Map<String, dynamic>.from(raw));
}
