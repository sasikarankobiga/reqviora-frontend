part of 'studio_state.dart';

extension _StudioPersistence on StudioController {
  Future<void> _loadDraft(ApiClient api) async {
    if (!_sessionCurrent || loaded || loading) return;
    loading = true;
    _notifyStudioState();
    if (isLocalDemo) {
      try {
        final record = DemoProjectsRepository().lookup(projectId);
        if (record != null) {
          draft.name = '${record['name'] ?? draft.name}';
          draft.category = '${record['industry'] ?? draft.category}';
          final target =
              '${record['primaryPlatform'] ?? 'mobile'}'.toLowerCase();
          draft.target =
              target == 'web'
                  ? 'Web'
                  : target == 'desktop'
                  ? 'Desktop'
                  : 'Mobile';
          draft.targets
            ..clear()
            ..add(draft.target);
          draft.idea = '${record['description'] ?? ''}';
        }
        final saved = demoRead(
          'studio:${frontendIdentity.storageScope}:$projectId',
        );
        if (saved != null) {
          draft = StudioDraft.fromJson(
            Map<String, dynamic>.from(jsonDecode(saved) as Map),
          );
        }
        serverSaved = true;
      } catch (_) {
        error = 'This project could not be loaded from local browser storage.';
      } finally {
        loaded = true;
        loading = false;
        _notifyStudioState();
      }
      return;
    }
    try {
      try {
        final response = await api.get(
          '/api/projects/$projectId/drafts/current',
        );
        if (!_sessionCurrent) return;
        if (response is! Map || response['draft'] is! Map) {
          throw const FormatException('Invalid current draft response.');
        }
        token = _readToken(response);
        rawDraft = Map<String, dynamic>.from(response['draft'] as Map);
        if (rawDraft['studioV7'] is Map) {
          draft = StudioDraft.fromJson(
            Map<String, dynamic>.from(rawDraft['studioV7'] as Map),
          );
        }
        if (response['approvedRevisionId'] != null) draft.approved = true;
      } on ApiException catch (e) {
        if (e.statusCode != 404) rethrow;
      }
      if (!_sessionCurrent) return;
      final project = await api.get('/api/projects/$projectId');
      if (!_sessionCurrent) return;
      if (project is! Map || project['id'] != projectId) {
        throw const FormatException('Invalid project response.');
      }
      if (draft.name == 'Untitled project') {
        draft.name = '${project['name'] ?? draft.name}';
        draft.category = '${project['industry'] ?? draft.category}';
        final t = '${project['primaryPlatform'] ?? 'mobile'}'.toLowerCase();
        draft.target =
            t == 'web'
                ? 'Web'
                : t == 'desktop'
                ? 'Desktop'
                : 'Mobile';
        draft.targets
          ..clear()
          ..add(draft.target);
      }
      serverSaved = rawDraft['studioV7'] is Map;
      _serverDraftReady = true;
    } catch (_) {
      error =
          'Backend unavailable: continue editing locally. Draft is not saved to the server.';
    } finally {
      loaded = true;
      loading = false;
      _notifyStudioState();
    }
  }

  Future<bool> _saveDraft(
    ApiClient api, {
    bool publishReviewSources = false,
    int? advanceToStep,
  }) async {
    if (!_sessionCurrent || saving || draft.approved) return false;
    if (!isLocalDemo && !_serverDraftReady) {
      error =
          'The current server draft could not be loaded. Reopen the project before saving.';
      _notifyStudioState();
      return false;
    }
    final requestedStep =
        (advanceToStep ?? draft.highestStep).clamp(1, 8).toInt();
    final savedStep =
        requestedStep > draft.highestStep ? requestedStep : draft.highestStep;
    saving = true;
    error = null;
    _notifyStudioState();
    if (isLocalDemo) {
      try {
        draft.lastSavedAt = DateTime.now().toUtc().toIso8601String();
        demoWrite(
          'studio:${frontendIdentity.storageScope}:$projectId',
          jsonEncode({...draft.toJson(), 'highestStep': savedStep}),
        );
        draft.highestStep = savedStep;
        serverSaved = true;
        return true;
      } catch (_) {
        serverSaved = false;
        error =
            'Browser storage is blocked. Download the draft ZIP before closing.';
        return false;
      } finally {
        saving = false;
        _notifyStudioState();
      }
    }
    final before = localRevision;
    try {
      final data = {
        ...rawDraft,
        'studioV7': {...draft.toJson(), 'highestStep': savedStep},
      };
      if (publishReviewSources) appendStudioReviewSources(data, draft);
      final response = await api.put(
        '/api/projects/$projectId/drafts/current',
        {'draft': data, 'expectedConcurrencyToken': token},
      );
      if (!_sessionCurrent) return false;
      if (response is! Map) {
        throw const FormatException('Invalid save response.');
      }
      token = _readToken(response);
      rawDraft = data;
      serverSaved = before == localRevision;
      if (savedStep > draft.highestStep) {
        draft.highestStep = savedStep;
      }
      draft.lastSavedAt = DateTime.now().toUtc().toIso8601String();
      return serverSaved;
    } catch (e) {
      error =
          e is ApiException && e.statusCode == 409
              ? 'Draft conflict: reload and compare remote changes before saving.'
              : 'Draft was not saved to the backend. ${e is ApiException ? e.message : 'Check your connection.'}';
      serverSaved = false;
      return false;
    } finally {
      saving = false;
      _notifyStudioState();
    }
  }
}
