import 'dart:convert';

/// Advisory relationships from an already verified approved snapshot.
/// No explicit action assignment or permission to mutate a revision is implied.
class RequirementImpact {
  RequirementImpact({
    required this.requirementId,
    required Iterable<String> featureIds,
    required Iterable<String> screenIds,
    required Iterable<String> componentIds,
    required Iterable<String> actionIds,
    required Iterable<String> routeIds,
    required Iterable<String> destinationIds,
  }) : featureIds = List.unmodifiable(featureIds),
       screenIds = List.unmodifiable(screenIds),
       componentIds = List.unmodifiable(componentIds),
       actionIds = List.unmodifiable(actionIds),
       routeIds = List.unmodifiable(routeIds),
       destinationIds = List.unmodifiable(destinationIds);

  final String requirementId;
  final List<String> featureIds, screenIds, componentIds, actionIds,
      routeIds, destinationIds;
}

class RequirementImpactIndex {
  RequirementImpactIndex._(this.requirements, this._features, this._screens,
      this._components, this._actions, this._routes);

  final Map<String, String> requirements;
  final Map<String, Map> _features, _screens, _components, _actions, _routes;

  static Map<String, Map>? _index(Object? value) {
    if (value is! List) return null;
    final result = <String, Map>{};
    for (final row in value) {
      if (row is! Map) return null;
      final id = row['id'];
      if (id is! String || id.isEmpty || result.containsKey(id)) return null;
      result[id] = row;
    }
    return result;
  }

  static List<String> _ids(Object? raw) =>
      raw is List ? raw.whereType<String>().toList() : const [];

  static RequirementImpactIndex? fromSnapshot(String snapshot) {
    try {
      final decoded = jsonDecode(snapshot);
      if (decoded is! Map || decoded['blueprint'] is! Map) return null;
      final blueprint = decoded['blueprint'] as Map;
      final requirements = _index(blueprint['requirements']);
      final features = _index(blueprint['features']);
      final screens = _index(blueprint['screens']);
      final components = _index(blueprint['components']);
      final actions = _index(blueprint['actions']);
      final routes = _index(blueprint['navigation']);
      if (requirements == null || features == null || screens == null ||
          components == null || actions == null || routes == null) {
        return null;
      }
      return RequirementImpactIndex._(
        Map.unmodifiable({
          for (final row in requirements.entries)
            if (row.value['status'] == 'confirmed')
              row.key: row.value['text'] is String
                  ? row.value['text'] as String
                  : row.key,
        }),
        features, screens, components, actions, routes,
      );
    } on FormatException {
      return null;
    }
  }

  RequirementImpact? forRequirement(String id) {
    if (!requirements.containsKey(id)) return null;
    final features = {
      for (final row in _features.entries)
        if (_ids(row.value['requirementIds']).contains(id)) row.key,
    };
    final screens = {
      for (final row in _screens.entries)
        if (_ids(row.value['featureIds']).any(features.contains)) row.key,
    };
    final components = <String>{};
    for (final screen in screens) {
      for (final component in _ids(_screens[screen]!['componentIds'])) {
        if (_components[component]?['screenId'] == screen) {
          components.add(component);
        }
      }
    }
    final actions = <String>{};
    for (final component in components) {
      for (final action in _ids(_components[component]!['actionIds'])) {
        if (_actions[action]?['componentId'] == component) actions.add(action);
      }
    }
    final routes = <String>{};
    final destinations = <String>{};
    for (final action in actions) {
      final entry = _actions[action]!;
      final routeId = entry['navigationId'];
      if (routeId is! String) continue;
      final route = _routes[routeId];
      final source = _components[entry['componentId']]?['screenId'];
      if (route == null || route['actionId'] != action ||
          route['sourceScreenId'] != source) {
        continue;
      }
      final target = route['targetScreenId'];
      if (target is! String || !_screens.containsKey(target)) continue;
      routes.add(routeId);
      destinations.add(target);
    }
    return RequirementImpact(
      requirementId: id, featureIds: features, screenIds: screens,
      componentIds: components, actionIds: actions, routeIds: routes,
      destinationIds: destinations,
    );
  }
}
