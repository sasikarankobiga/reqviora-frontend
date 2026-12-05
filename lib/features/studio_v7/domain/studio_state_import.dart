part of 'studio_state.dart';

extension _StudioImport on StudioController {
  /// Save existing edits first, then perform the server's append-only import
  /// against the resulting concurrency token. Never replace local edits with
  /// a stale response, including edits made while the provider is processing.
  Future<bool> _importStitchDesign(
    ApiClient api,
    String designRef,
    String previewScreenId,
  ) async {
    if (!canUseServerAi || saving) return false;

    if (draft.screens.any((screen) => screen.id == previewScreenId)) {
      error = 'This design is already imported. Edit the existing screen.';
      _notifyStudioState();
      return false;
    }

    final originalDraft = draft;
    final originalRevision = localRevision;

    if (!await save(api)) return false;

    if (!identical(draft, originalDraft) || localRevision != originalRevision) {
      error = 'Draft changed before import. Retrieve the preview again.';
      _notifyStudioState();
      return false;
    }
    if (!canUseServerAi || saving || token == null) return false;
    final before = localRevision;
    final expectedToken = token!;
    saving = true;
    error = null;
    _notifyStudioState();
    try {
      final response = await api.postProvider(
        '/api/projects/$projectId/stitch/designs/import',
        {'designRef': designRef, 'expectedConcurrencyToken': expectedToken},
      );
      if (!_sessionCurrent) return false;
      if (response is! Map ||
          response['draft'] is! Map ||
          response['approvedRevisionId'] != null) {
        throw const FormatException('Invalid import receipt.');
      }
      final serverDraft = Map<String, dynamic>.from(response['draft'] as Map);
      if (serverDraft['studioV7'] is! Map) {
        throw const FormatException('Imported Studio draft missing.');
      }
      final screens = (serverDraft['studioV7'] as Map)['screens'];

      if (screens is! List) {
        throw const FormatException('Imported screen list is missing.');
      }

      final matching =
          screens
              .where((item) => item is Map && item['id'] == previewScreenId)
              .toList();

      if (matching.length != 1) {
        throw const FormatException('Imported screen identity is invalid.');
      }

      final screen = validateImportedStitchScreen(
        matching.single,
        previewScreenId,
      );

      final nextToken = _readToken(response);
      final editedWhileImporting = localRevision != before;
      if (!draft.screens.any((s) => s.id == screen.id)) {
        change(() => draft.screens.add(screen));
      }
      // Server returns the complete preserved envelope. Later saves merge the
      // live editor state into it using the new token.
      rawDraft = serverDraft;
      token = nextToken;
      serverSaved = !editedWhileImporting;
      return true;
    } catch (e) {
      serverSaved = false;
      error =
          e is ApiException && e.statusCode == 409
              ? 'Draft conflict. Reopen and compare remote changes before importing.'
              : 'Import was not confirmed. Check the saved draft before retrying.';
      return false;
    } finally {
      saving = false;
      _notifyStudioState();
    }
  }
}
