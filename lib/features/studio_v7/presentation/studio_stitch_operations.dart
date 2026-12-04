part of 'studio_stitch_dialog.dart';

extension _StitchOperations on _StudioStitchDialogState {
  Future<void> _run(Future<void> Function() action) async {
    if (busy || c.saving || !c.canUseServerAi) return;

    final controller = c;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        identical(widget.controller, controller) &&
        authSession.generation == generation;

    _refreshStitch(() {
      busy = true;
      notice = null;
    });

    try {
      await action();
    } catch (e) {
      if (current()) {
        _refreshStitch(() => notice = studioAiError(e));
      }
    } finally {
      if (current()) {
        _refreshStitch(() => busy = false);
      }
    }
  }

  bool _currentOperation(
    StudioController controller,
    StudioDraft draft,
    int revision,
    int generation,
  ) =>
      mounted &&
      identical(widget.controller, controller) &&
      identical(controller.draft, draft) &&
      controller.localRevision == revision &&
      authSession.generation == generation &&
      controller.canUseServerAi &&
      !controller.saving;

  Future<void> _generate({StudioDesignRef? design}) => _run(() async {
    if (!consent) return;
    final controller = c;
    final draft = controller.draft;
    final revision = controller.localRevision;
    final generation = authSession.generation;

    bool current() =>
        _currentOperation(controller, draft, revision, generation);

    if (design != null &&
        !draft.stitchDesigns.any((item) => item['designRef'] == design.ref)) {
      return;
    }

    final repo = repository;
    final confirmed = await repo.confirmedRequirements();

    if (!current()) return;
    if (confirmed.isEmpty) {
      _refreshStitch(
        () =>
            notice =
                'Confirm requirements in AI source review before generating a Stitch design.',
      );
      return;
    }
    final d = c.draft;
    if (d.screens.isEmpty) {
      _refreshStitch(
        () => notice = 'Select a screen kit or add screens in Step 2 first.',
      );
      return;
    }
    String hex(int value) =>
        '#${(value & 0xffffff).toRadixString(16).padLeft(6, '0')}';
    final text =
        'Project: ${d.name}\nCategory: ${d.category}\n'
        'Confirmed requirements:\n${confirmed.join("\n")}\n'
        'Selected kit screens and features: ${d.screens.map((s) => "${s.name}: ${s.features.join(", ")}").join("; ")}\n'
        'Audience: ${d.audiences.join(", ")}\n'
        'Theme: ${d.dark ? "dark" : "light"}, primary ${hex(d.primaryColor)}, accent ${hex(d.accentColor)}, '
        'background ${hex(d.backgroundColor)}, typography ${d.font}, component pack ${d.componentPack}.\n'
        'Instructions: ${prompt.text.trim()}';
    if (text.length > 8000) {
      _refreshStitch(
        () =>
            notice =
                'Design context exceeds 8,000 characters. Shorten the design instructions or project scope.',
      );
      return;
    }
    if (d.stitchDesigns.length > 20) {
      _refreshStitch(
        () =>
            notice =
                'This draft has too many saved designs for another generation of up to 20 results.',
      );
      return;
    }
    _refreshStitch(
      () =>
          notice =
              'Waiting for Stitch. Avoid retrying a generation until its result is known.',
    );
    final results = await repo.generate(text, device, designRef: design?.ref);
    if (!current()) {
      if (mounted &&
          identical(widget.controller, controller) &&
          authSession.generation == generation) {
        _refreshStitch(
          () =>
              notice =
                  'Draft changed during generation. No result was applied. Check provider status before retrying.',
        );
      }
      return;
    }

    repo.ensureSession();
    final currentDraft = controller.draft;
    c.change(() {
      for (final result in results) {
        if (currentDraft.stitchDesigns.length < 40 &&
            !currentDraft.stitchDesigns.any(
              (item) => item['designRef'] == result.ref,
            )) {
          currentDraft.stitchDesigns.add({
            'designRef': result.ref,
            'name': result.name,
          });
        }
      }
    });
    selected = results.first;
    preview = null;
    final saved = await controller.save(ref.read(apiClientProvider));
    if (!mounted ||
        !identical(widget.controller, controller) ||
        authSession.generation != generation) {
      return;
    }
    _refreshStitch(
      () =>
          notice =
              saved
                  ? 'Received ${results.length} provider design(s). Select a reference to preview.'
                  : 'Received provider designs, but references could not be saved. Check draft status.',
    );
  });

  Future<void> _preview(StudioDesignRef design) => _run(() async {
    final controller = c;
    final draft = controller.draft;
    final revision = controller.localRevision;
    final generation = authSession.generation;

    bool current() =>
        _currentOperation(controller, draft, revision, generation);

    if (!draft.stitchDesigns.any((item) => item['designRef'] == design.ref)) {
      return;
    }

    final repo = repository;
    // Do not leave a previous design importable when another retrieval fails.
    _refreshStitch(() {
      selected = design;
      preview = null;
      notice = 'Retrieving saved Stitch design…';
    });
    final retrieved = await repo.retrieve(design.ref);
    if (!current()) return;

    final result = await repo.preview(retrieved.ref);
    if (!current()) return;
    repo.ensureSession();
    _refreshStitch(() {
      selected = retrieved;
      preview = result;
      previewDraft = draft;
      previewRevision = revision;
      previewGeneration = generation;
      previewController = controller;
      notice = 'Editable semantic preview received.';
    });
  });

  Future<void> _import() => _run(() async {
    final design = selected;
    final screen = preview;
    if (design == null || screen == null) return;

    final controller = c;
    final generation = authSession.generation;

    if (!identical(previewController, controller) ||
        !identical(previewDraft, controller.draft) ||
        previewRevision != controller.localRevision ||
        previewGeneration != generation ||
        !controller.draft.stitchDesigns.any(
          (item) => item['designRef'] == design.ref,
        )) {
      _refreshStitch(() {
        preview = null;
        notice =
            'The draft changed. Retrieve the design preview again before importing.';
      });
      return;
    }
    final ok = await controller.importStitchDesign(
      ref.read(apiClientProvider),
      design.ref,
      screen.id,
    );
    if (!mounted ||
        !identical(widget.controller, controller) ||
        authSession.generation != generation) {
      return;
    }

    if (ok) {
      _refreshStitch(() {
        preview = null;
        previewDraft = null;
        previewRevision = null;
        previewGeneration = null;
        previewController = null;
      });
    }

    _refreshStitch(
      () =>
          notice =
              ok
                  ? 'Editable screen is in your saved Studio draft. Close to continue editing.'
                  : c.error ?? 'Import was not confirmed. Check draft status.',
    );
  });
}
