import 'dart:convert';
import '../../../core/frontend_identity/frontend_identity.dart';
import '../../../core/demo/demo_storage.dart';
import '../domain/project.dart';
import '../domain/projects_repository.dart';

/// An on-device frontend implementation. No requests are sent to the .NET backend.
class DemoProjectsRepository implements ProjectsRepository {
  String get key => 'frontend-projects:${frontendIdentity.storageScope}';

  List<Map<String, dynamic>> _read() {
    final saved = demoRead(key);
    if (saved == null) return [];
    try {
      final data = jsonDecode(saved);
      if (data is List) {
        return data.whereType<Map>()
            .map((v) => Map<String, dynamic>.from(v)).toList();
      }
    } catch (_) { /* Report an empty list rather than invent records. */ }
    return [];
  }

  void _write(List<Map<String, dynamic>> projects) => demoWrite(key, jsonEncode(projects));

  Map<String, dynamic>? lookup(String id) {
    for (final item in _read()) { if (item['id'] == id) return item; }
    return null;
  }

  @override
  Future<List<ProjectSummary>> list() async => _read().map(ProjectSummary.fromJson).toList().reversed.toList();

  @override
  Future<ProjectSummary> create({
    required String name, required String description, required String category,
    required List<String> designTargets,
  }) async {
    final item = <String, dynamic>{
      'id': 'local-${DateTime.now().microsecondsSinceEpoch}',
      'name': name.trim(), 'description': description.trim(), 'industry': category,
      'primaryPlatform': designTargets.isEmpty ? 'mobile' : designTargets.first,
      'status': 'draft', 'createdAt': DateTime.now().toUtc().toIso8601String(),
    };
    final all = _read()..add(item);
    _write(all);
    return ProjectSummary.fromJson(item);
  }

  @override
  Future<ProjectSummary> update({required String projectId, required String name,
    required String description, required String category}) async {
    final all = _read();
    final index = all.indexWhere((p) => p['id'] == projectId);
    if (index < 0) throw StateError('Project was not found for the signed-in local account.');
    all[index] = {...all[index], 'name': name.trim(), 'description': description.trim(),
      'industry': category, 'updatedAt': DateTime.now().toUtc().toIso8601String()};
    _write(all);
    return ProjectSummary.fromJson(all[index]);
  }

  @override
  Future<ProjectDraft> draft(String projectId) async {
    final info = lookup(projectId);
    if (info == null) throw StateError('Project was not found for the signed-in local account.');
    final json = demoRead('studio:${frontendIdentity.storageScope}:$projectId');
    Map<String, dynamic> raw = {};
    if (json != null) {
      try { raw = {'studioV7': jsonDecode(json)}; } catch (_) { /* ignored */ }
    }
    return ProjectDraft.fromJson({
      'projectId': projectId, 'version': 1,
      'project': info, 'draft': raw,
    });
  }

  @override
  Future<ProjectDraft> saveIdentity(String projectId, Map<String, dynamic> values) async {
    final existing = await draft(projectId);
    final data = {...existing.rawDraft, 'identity': {...existing.identity, ...values}};
    data['identity']?.remove('expectedVersion');
    data['identity']?.remove('_expectedIdentity');
    // The Studio V7 editor is authoritative for browser workspace. No server changes.
    return ProjectDraft.fromJson({'projectId': projectId, 'version': existing.version + 1,
      'project': lookup(projectId) ?? <String, dynamic>{}, 'draft': data});
  }
}
