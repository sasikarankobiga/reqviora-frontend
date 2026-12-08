part of 'ai_extraction_panel.dart';

extension _ExtractionReview on _AiExtractionPanelState {
  Future<void> stage(Map<String, dynamic> candidate) async {
    final projectId = widget.workspace.projectId;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.workspace.projectId == projectId &&
        authSession.generation == generation;

    if (blocked) return;

    final id = (candidate['id'] ?? '').toString();

    if (id.isEmpty) {
      _refreshExtraction(() => error = 'Candidate ID is missing.');
      return;
    }

    _refreshExtraction(() {
      busy = true;
      error = null;
      message = null;
    });

    try {
      final repository = ref.read(aiIntelligenceRepositoryProvider);

      final review = await repository.getReview(projectId, id);

      if (!current()) return;

      _refreshExtraction(() {
        serverReviews[id] = review;
        message = 'Server review status loaded.';
      });
    } catch (failure) {
      if (current()) {
        _refreshExtraction(() => error = describeError(failure));
      }
    } finally {
      if (current()) {
        _refreshExtraction(() => busy = false);
      }
    }
  }

  Future<void> refreshReview(String id) async {
    final projectId = widget.workspace.projectId;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.workspace.projectId == projectId &&
        authSession.generation == generation;

    if (blocked || id.isEmpty) return;

    _refreshExtraction(() {
      busy = true;
      error = null;
      message = null;
    });

    try {
      final review = await ref
          .read(aiIntelligenceRepositoryProvider)
          .getReview(projectId, id);

      if (!current()) return;

      _refreshExtraction(() {
        serverReviews[id] = review;
        message = 'Server review status refreshed.';
      });
    } catch (failure) {
      if (current()) {
        _refreshExtraction(() => error = describeError(failure));
      }
    } finally {
      if (current()) {
        _refreshExtraction(() => busy = false);
      }
    }
  }

  Future<void> submitDecision(
    String id,
    String decision, {
    String? editedTitle,
    String? editedDescription,
  }) async {
    final projectId = widget.workspace.projectId;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.workspace.projectId == projectId &&
        authSession.generation == generation;

    if (blocked) return;

    final currentReview = serverReviews[id];
    final revision = currentReview?['revision'];

    if (revision is! int || revision < 1) {
      _refreshExtraction(
        () => error = 'Refresh the server review before continuing.',
      );
      return;
    }

    _refreshExtraction(() {
      busy = true;
      error = null;
      message = null;
    });

    try {
      final repository = ref.read(aiIntelligenceRepositoryProvider);

      final receipt = await repository.submitReview(
        projectId: projectId,
        requirementId: id,
        expectedRevision: revision,
        decision: decision,
        editedTitle: editedTitle,
        editedDescription: editedDescription,
      );

      if (!current()) return;

      _refreshExtraction(() {
        serverReviews[id] = {
          ...currentReview!,
          'status': receipt['status'],
          'revision': receipt['revision'],
          if (decision == 'edit') 'title': editedTitle,
          if (decision == 'edit') 'description': editedDescription,
        };

        message =
            decision == 'edit'
                ? 'Edit saved. Explicitly accept the revised requirement.'
                : 'Server decision recorded: ${receipt['status']}';
      });
    } catch (failure) {
      if (current()) {
        _refreshExtraction(() => error = describeError(failure));
      }
    } finally {
      if (current()) {
        _refreshExtraction(() => busy = false);
      }
    }
  }

  Future<void> editReview(Map<String, dynamic> candidate) async {
    final projectId = widget.workspace.projectId;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.workspace.projectId == projectId &&
        authSession.generation == generation;

    if (blocked) return;

    final id = candidate['id'].toString();
    final currentReview = serverReviews[id];

    if (currentReview == null) return;

    var title = (currentReview['title'] ?? candidate['title'] ?? '').toString();
    var description =
        (currentReview['description'] ?? candidate['description'] ?? '')
            .toString();

    final edited = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const LocalizedUiText('Edit server requirement'),
            content: SingleChildScrollView(
              child: SizedBox(
                width: 450,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      initialValue: title,
                      maxLength: 200,
                      onChanged: (value) => title = value,
                      decoration: InputDecoration(
                        labelText: uiText(
                          context,
                          'Requirement title',
                          'தேவையின் தலைப்பு',
                        ),
                      ),
                    ),
                    TextFormField(
                      initialValue: description,
                      maxLength: 4000,
                      minLines: 3,
                      maxLines: 6,
                      onChanged: (value) => description = value,
                      decoration: InputDecoration(
                        labelText: uiText(context, 'Description', 'விளக்கம்'),
                      ),
                    ),
                    Text(uiText(
                      dialogContext,
                      'Editing returns the requirement to Suggested. A separate Accept decision is required.',
                      'திருத்திய தேவை மீண்டும் பரிந்துரை நிலைக்கு மாறும். தனியாக ஏற்றுக்கொள்ள வேண்டும்.',
                    )),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const LocalizedUiText('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const LocalizedUiText('Save edit'),
              ),
            ],
          ),
    );

    if (!current() ||
        edited != true ||
        blocked ||
        !identical(serverReviews[id], currentReview)) {
      return;
    }

    if (title.trim().isEmpty) {
      _refreshExtraction(() => error = 'Requirement title is required.');
      return;
    }

    await submitDecision(
      id,
      'edit',
      editedTitle: title.trim(),
      editedDescription: description.trim(),
    );
  }

  Future<void> openClarifications({String? requirementId}) async {
    final projectId = widget.workspace.projectId;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.workspace.projectId == projectId &&
        authSession.generation == generation;

    if (busy) return;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder:
          (_) => ClarificationDialog(
            projectId: projectId,
            draftVersion: widget.workspace.version,
            requirementId: requirementId,
            readOnly: widget.disabled,
          ),
    );

    if (!current()) return;

    ref.invalidate(workspaceProvider(projectId));
  }
}
