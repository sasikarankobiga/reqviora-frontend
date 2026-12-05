import 'studio_models.dart';

StudioScreen validateImportedStitchScreen(dynamic raw, String expectedId) {
  if (raw is! Map ||
      raw['id'] != expectedId ||
      !RegExp(r'^stitch-[a-f0-9]{24}$').hasMatch(expectedId) ||
      raw['generated'] != true ||
      raw['name'] is! String ||
      (raw['name'] as String).trim().isEmpty ||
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
      elements.any((item) => item is! String || item.trim().isEmpty) ||
      elements.toSet().length != elements.length ||
      features.any((item) => item is! String)) {
    throw const FormatException('Invalid imported component list.');
  }

  final featureNames = <String>{};

  for (final feature in features.cast<String>()) {
    if (feature.trim().isEmpty ||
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
        ![...componentKinds, 'Header'].contains(property['kind'])) {
      throw const FormatException('Unsupported imported component.');
    }
  }

  return StudioScreen.fromJson(Map<String, dynamic>.from(raw));
}
