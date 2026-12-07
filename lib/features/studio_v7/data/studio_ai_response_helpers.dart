part of 'studio_ai_repository.dart';

List<Map<String, String>> parseStudioBuilderSuggestions(String json) {
  final value = jsonDecode(json);
  if (value is! Map ||
      value['schemaVersion'] != '1.0' ||
      value.length != 7 ||
      ![
        'schemaVersion',
        'audiences',
        'roles',
        'features',
        'screens',
        'navigation',
        'nextSteps',
      ].every(value.containsKey)) {
    throw const FormatException('Unsupported AI suggestion schema.');
  }
  final suggestions = <Map<String, String>>[];
  void add(String kind, String title) {
    suggestions.add({'kind': kind, 'title': title, 'status': 'pending'});
  }

  bool valid(dynamic item) =>
      item is String &&
      item.trim().isNotEmpty &&
      item.length <= 200 &&
      !RegExp(r'[\x00-\x1f\x7f-\x9f]').hasMatch(item);
  const fields = {
    'audiences': 'audience',
    'roles': 'role',
    'features': 'feature',
    'screens': 'screen',
    'nextSteps': 'next step',
  };
  for (final field in fields.entries) {
    final list = value[field.key];
    if (list is! List ||
        list.length > 30 ||
        list.any((item) => !valid(item)) ||
        list.toSet().length != list.length) {
      throw const FormatException('Invalid AI suggestions.');
    }
    for (final item in list) {
      add(field.value, item as String);
    }
  }
  final routes = value['navigation'];
  final screens = value['screens'] as List;
  if (routes is! List || routes.length > 30) {
    throw const FormatException('Invalid navigation suggestions.');
  }
  final seenRoutes = <(String, String, String)>{};
  for (final route in routes) {
    if (route is! Map ||
        route.length != 3 ||
        !screens.contains(route['from']) ||
        !screens.contains(route['to']) ||
        !valid(route['trigger']) ||
        !seenRoutes.add((
          route['from'] as String,
          route['to'] as String,
          route['trigger'] as String,
        ))) {
      throw const FormatException('Invalid navigation suggestion.');
    }
    add(
      'navigation',
      "${route['from']} → ${route['to']} (${route['trigger']})",
    );
  }
  return suggestions;
}

String studioAiError(Object error) {
  if (isExternalAiConsentError(error)) return externalAiConsentMessage;
  if (error is ApiException) {
    if (error.message.startsWith('STITCH_ASSET_UNAVAILABLE (HTTP ')) {
      return 'Stitch design assets are unavailable. Keep the saved design reference and retry its preview when the provider is ready. No editable screen was imported.';
    }
    if (error.message.startsWith('STITCH_TOOL_FAILED (HTTP ')) {
      return 'Stitch could not complete the provider operation. Check the saved design reference before retrying; no new result was applied.';
    }
    return switch (error.statusCode) {
      0 ||
      504 => 'Request timed out or disconnected. Check status before retrying.',
      401 => 'Your session expired. Sign in again.',
      403 => 'Check your project edit permission.',
      404 =>
        'This operation or design is not available on the connected backend.',
      409 => 'Draft conflict. Reopen and compare the latest saved draft.',
      429 => 'Provider quota or rate limit reached. Try again later.',
      503 => 'The provider is not configured or is unavailable.',
      _ =>
        'AI request failed (HTTP ${error.statusCode}). No result was applied.',
    };
  }
  return 'Invalid or unavailable AI response. No result was applied.';
}
