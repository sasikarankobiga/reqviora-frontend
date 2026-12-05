import 'package:flutter/material.dart';
import '../../../core/auth/auth_session.dart';
import '../../../l10n/language_settings.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../projects/application/projects_providers.dart';
import '../data/studio_ai_repository.dart';
import '../domain/studio_state.dart';
import '../domain/studio_stitch_context.dart';
import 'studio_ui.dart';
import '../../privacy/presentation/external_ai_policy_dialog.dart';

part 'studio_stitch_view.dart';
part 'studio_stitch_operations.dart';

/// Shows the semantic import preview, not executable provider HTML.
class StudioStitchDialog extends ConsumerStatefulWidget {
  const StudioStitchDialog({super.key, required this.controller});
  final StudioController controller;

  @override
  ConsumerState<StudioStitchDialog> createState() => _StudioStitchDialogState();
}

class _StudioStitchDialogState extends ConsumerState<StudioStitchDialog> {
  final prompt = TextEditingController();
  bool consent = false;
  int _sessionGeneration = authSession.generation;
  bool busy = false;
  int _operationIdentity = 0;
  late String device;
  String? notice;
  StudioDesignRef? selected;
  StudioScreen? preview;
  StudioDraft? previewDraft;
  int? previewRevision;
  int? previewGeneration;
  StudioController? previewController;

  StudioController get c => widget.controller;
  StudioAiRepository get repository =>
      StudioAiRepository(ref.read(apiClientProvider), c.projectId);

  @override
  void initState() {
    super.initState();
    device = switch (c.draft.target) {
      'Mobile' => 'MOBILE',
      'Tablet' => 'TABLET',
      _ => 'DESKTOP',
    };
  }

  @override
  void didUpdateWidget(StudioStitchDialog oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.controller, widget.controller) ||
        _sessionGeneration != authSession.generation) {
      _sessionGeneration = authSession.generation;
      _operationIdentity++;
      consent = false;
      busy = false;
      notice = null;
      selected = null;
      preview = null;
      previewDraft = null;
      previewRevision = null;
      previewGeneration = null;
      previewController = null;
      prompt.clear();
      device = switch (c.draft.target) {
        'Mobile' => 'MOBILE',
        'Tablet' => 'TABLET',
        _ => 'DESKTOP',
      };
    }
  }

  @override
  void dispose() {
    prompt.dispose();
    super.dispose();
  }

  bool get hasSavedSelection =>
      selected != null &&
      c.draft.stitchDesigns.any((item) => item['designRef'] == selected!.ref);

  bool get hasCurrentPreview =>
      preview != null &&
      hasSavedSelection &&
      identical(previewController, c) &&
      identical(previewDraft, c.draft) &&
      previewRevision == c.localRevision &&
      previewGeneration == authSession.generation;

  void _changeDevice(String? value) {
    if (value == null || value == device || busy) {
      return;
    }

    _refreshStitch(() {
      device = value;
      preview = null;
      previewDraft = null;
      previewRevision = null;
      previewGeneration = null;
      previewController = null;
      notice =
          selected == null
              ? null
              : 'Preview device changed. Retrieve the selected design again.';
    });
  }

  void _refreshStitch(VoidCallback action) => setState(action);

  @override
  Widget build(BuildContext context) => _buildStitch(context);
}
