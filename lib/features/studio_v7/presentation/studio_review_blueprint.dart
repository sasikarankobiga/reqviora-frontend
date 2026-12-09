part of 'studio_review.dart';

extension _StudioReviewBlueprint on _StudioReviewPageState {
  Future<void> _openServerBuilder(int step) async {
    final controller = widget.controller;
    final projectId = widget.projectId;
    final generation = authSession.generation;
    final revision = controller.localRevision;
    if (controller.saving || mapping || projecting) return;
    if (!controller.serverSaved &&
        !controller.draft.approved &&
        !await controller.save(ref.read(apiClientProvider))) {
      if (mounted &&
          widget.projectId == projectId &&
          identical(widget.controller, controller) &&
          authSession.generation == generation &&
          controller.localRevision == revision) {
        _updateReview(
          () =>
              message =
                  'Save the Studio draft before opening the server workflow.',
        );
      }
      return;
    }
    if (mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, controller) &&
        authSession.generation == generation &&
        controller.localRevision == revision &&
        !controller.saving &&
        (controller.serverSaved || controller.draft.approved)) {
      context.go('/projects/$projectId/builder/$step');
    }
  }

  Future<void> _mapBlueprint() async {
    final c = widget.controller;
    if (mapping ||
        projecting ||
        !c.canUseServerAi ||
        c.draft.approved ||
        c.saving) {
      return;
    }
    final originalDraft = c.draft;
    final projectId = widget.projectId;
    final generation = authSession.generation;

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, c) &&
        identical(c.draft, originalDraft) &&
        authSession.generation == generation &&
        !c.draft.approved;

    _updateReview(() => mapping = true);
    try {
      final api = ref.read(apiClientProvider);
      if (c.draft.screens.isEmpty ||
          c.draft.screens.any((screen) => screen.features.isEmpty)) {
        if (mounted) {
          _updateReview(
            () =>
                message =
                    'Add at least one feature to every screen before mapping.',
          );
        }
        return;
      }
      final revision = c.localRevision;
      final requirements = await StudioBlueprintRepository(
        api,
      ).confirmedCandidates(widget.projectId);
      if (!mounted ||
          !current() ||
          !c.canUseServerAi ||
          c.localRevision != revision ||
          c.saving) {
        return;
      }
      final links = await showStudioMappingDialog(
        context,
        c.draft,
        requirements,
      );
      if (!mounted ||
          !current() ||
          links == null ||
          !c.canUseServerAi ||
          c.localRevision != revision ||
          c.saving) {
        return;
      }
      final ok = await c.mapCanonicalBlueprint(api, links, revision);
      if (mounted &&
          widget.projectId == projectId &&
          identical(widget.controller, c) &&
          authSession.generation == generation) {
        _updateReview(
          () =>
              message =
                  ok
                      ? 'Canonical Blueprint saved. Open server review to validate and approve.'
                      : c.error ?? 'Draft changed. Review mappings again.',
        );
      }
    } catch (_) {
      if (current()) {
        _updateReview(
          () =>
              message =
                  'Confirmed requirements or mapping endpoint unavailable. Check backend configuration.',
        );
      }
    } finally {
      if (mounted &&
          widget.projectId == projectId &&
          identical(widget.controller, c) &&
          authSession.generation == generation) {
        _updateReview(() => mapping = false);
      }
    }
  }

  Future<void> _previewProjection() async {
    if (projecting || mapping || widget.controller.saving) return;
    _updateReview(() => projecting = true);
    final controller = widget.controller;
    final projectId = widget.projectId;
    final generation = authSession.generation;
    final api = ref.read(apiClientProvider);

    bool current() =>
        mounted &&
        widget.projectId == projectId &&
        identical(widget.controller, controller) &&
        authSession.generation == generation;
    try {
      if (!controller.serverSaved &&
          !controller.draft.approved &&
          !await controller.save(api)) {
        if (current()) {
          _updateReview(
            () =>
                message =
                    'Save the Studio draft before requesting the projection.',
          );
        }
        return;
      }
      if (!mounted ||
          !current() ||
          controller.saving ||
          (!controller.serverSaved && !controller.draft.approved)) {
        return;
      }
      final originalDraft = controller.draft;
      final revision = controller.localRevision;
      final token = controller.token;
      final preview = await StudioBlueprintRepository(
        api,
      ).projectDraft(projectId);
      if (!mounted ||
          !current() ||
          !identical(controller.draft, originalDraft) ||
          controller.localRevision != revision ||
          controller.token != token ||
          controller.saving) {
        return;
      }
      await showDialog<void>(
        context: context,
        builder:
            (dialogContext) => AlertDialog(
              title: Text(
                uiText(dialogContext, 'Blueprint projection · Draft ${preview.draftVersion}', 'வடிவமைப்பு முன்னோட்டம் · வரைவு ${preview.draftVersion}'),
              ),
              content: SizedBox(
                width: 780,
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(uiText(dialogContext, 'Read-only preview. Official approval uses a separately saved and validated Blueprint.', 'படிக்க மட்டுமான முன்னோட்டம். அதிகாரப்பூர்வ அங்கீகாரம் தனியாகச் சேமித்து சரிபார்க்கப்பட்ட வடிவமைப்பு வரைவைப் பயன்படுத்துகிறது.')),
                      for (final issue in preview.issues)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(studioBuilderLabel(dialogContext, issue)),
                        ),
                      const SizedBox(height: 12),
                      SafePreview(blueprint: preview.blueprint),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(uiText(dialogContext, 'Close', 'மூடு')),
                ),
              ],
            ),
      );
    } catch (error) {
      if (current()) {
        _updateReview(
          () => message = 'Studio Blueprint projection unavailable: $error',
        );
      }
    } finally {
      if (current()) {
        _updateReview(() => projecting = false);
      }
    }
  }
}
