part of 'ai_extraction_panel.dart';

extension _ExtractionOperations on _AiExtractionPanelState {
  Future<void> recoverReviews() async {
    if (blocked || candidates.isEmpty) return;

    final projectId = widget.workspace.projectId;
    final generation = authSession.generation;

    for (final candidate in List.of(candidates)) {
      if (!mounted ||
          widget.workspace.projectId != projectId ||
          authSession.generation != generation ||
          widget.disabled) {
        return;
      }
      await refreshReview(candidate['id'].toString());
    }
  }

  Future<void> extract() async {
    if (blocked || !consent || sources.isEmpty) {
      return;
    }

    final originalWorkspace = widget.workspace;
    final projectId = originalWorkspace.projectId;
    final version = originalWorkspace.version;
    final generation = authSession.generation;

    bool sameSession() =>
        mounted &&
        authSession.generation == generation &&
        widget.workspace.projectId == projectId;

    bool current() =>
        sameSession() &&
        widget.workspace.version == version &&
        !widget.disabled;

    final textParts = <String>[];
    final evidence = <Map<String, dynamic>>[];

    for (final source in sources) {
      final id = source['id'].toString();
      final text = source['text'].toString();

      textParts.add(text);
      evidence.add({
        'sourceId': id,
        'locator': 'text:0-${text.length}',
        'pageNumber': null,
        'startOffset': 0,
        'endOffset': text.length,
        'quote': text,
      });
    }

    final input = textParts.join('\n\n');

    if (input.length > 100000) {
      _refreshExtraction(() {
        error = 'Select or shorten sources to at most 100000 characters.';
      });
      return;
    }

    _refreshExtraction(() {
      busy = true;
      error = null;
      message = null;
    });

    try {
      final result = await ref
          .read(aiIntelligenceRepositoryProvider)
          .extractRequirements(
            projectId: projectId,
            languageCode: language,
            inputText: input,
            evidence: evidence,
            consentGranted: consent,
          );

      if (!current()) return;

      final repository = ref.read(workspaceRepositoryProvider);
      final latest = await repository.load(projectId);

      if (!current()) return;

      if (latest.projectId != projectId || latest.version != version) {
        throw StateError('Workspace changed. Reload and retry.');
      }

      final merged = <String, Map<String, dynamic>>{
        for (final item in latest.items('aiCandidates'))
          item['id'].toString(): item,
      };

      for (final item in result) {
        final id = item['id'];

        if (id is! String || id.isEmpty) {
          throw const FormatException('Invalid candidate ID');
        }

        merged.putIfAbsent(id, () => item);
      }

      await repository.save(
        latest.projectId,
        'aiCandidates',
        latest.version,
        merged.values.toList(),
      );

      if (!current()) return;

      _refreshExtraction(() {
        candidates = merged.values.toList();
        message =
            '${result.length} AI suggestions received. Human review required.';
      });
      ref.invalidate(workspaceProvider(projectId));
    } catch (failure) {
      if (sameSession()) {
        _refreshExtraction(() => error = describeError(failure));
      }
    } finally {
      if (sameSession()) {
        _refreshExtraction(() => busy = false);
      }
    }
  }
}
