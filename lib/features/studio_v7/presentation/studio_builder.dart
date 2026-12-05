import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../projects/application/projects_providers.dart';
import '../domain/studio_state.dart';
import 'studio_shell.dart';
import 'studio_ui.dart';
import 'studio_design.dart';
import 'studio_review.dart';
import 'studio_identity.dart';
import '../domain/studio_suggestions.dart';
import '../domain/studio_layout_seed.dart';
import 'studio_visual_canvas.dart';
import 'studio_pack_library.dart';
import 'studio_interactions_v10.dart';
import 'studio_live_preview.dart';
import 'studio_step_health.dart';
import 'studio_theme_panel.dart';
import 'studio_brand_assets.dart';
import 'studio_ai_prompt.dart';
import 'studio_preview_dialog.dart';
import 'studio_builder_labels.dart';
import '../../../l10n/language_settings.dart';

part 'studio_builder_kits.dart';
part 'studio_builder_editing.dart';
part 'studio_builder_screens.dart';
part 'studio_builder_view.dart';
part 'studio_builder_selection.dart';

class StudioBuilderPage extends ConsumerStatefulWidget {
  const StudioBuilderPage({
    super.key,
    required this.projectId,
    required this.step,
  });
  final String projectId;
  final int step;
  @override
  ConsumerState<StudioBuilderPage> createState() => _StudioBuilderPageState();
}

class _StudioBuilderPageState extends ConsumerState<StudioBuilderPage> {
  void _refreshBuilder(VoidCallback change) => setState(change);

  int substep = 0;
  int selectedScreen = 0;
  String templateChoice = 'Standard';
  bool nextBusy = false;
  String? notice;
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => studioFor(widget.projectId).load(ref.read(apiClientProvider)),
    );
  }

  @override
  void didUpdateWidget(StudioBuilderPage old) {
    super.didUpdateWidget(old);
    if (old.step != widget.step) {
      substep = 0;
      selectedScreen = 0;
      notice = null;
    }
  }

  void update(StudioController c, VoidCallback f) {
    if (!c.draft.approved && !c.saving && !nextBusy) c.change(f);
  }

  Future<void> next(StudioController c) async {
    final d = c.draft;
    if (nextBusy || c.saving) return;
    if (d.approved) {
      if (widget.step == 2 && substep < 2) {
        setState(() => substep++);
        return;
      }
      context.go(
        '/projects/${widget.projectId}/studio/${(widget.step + 1).clamp(1, 8)}',
      );
      return;
    }
    if (widget.step == 1 && d.audiences.isEmpty && d.audience.trim().isEmpty) {
      message('Add a target audience before continuing.');
      return;
    }
    if (widget.step == 2) {
      if (d.screens.isEmpty) {
        message('Choose at least one screen.');
        return;
      }
      if (substep == 0) {
        setState(() {
          substep = 1;
          selectedScreen = 0;
        });
        return;
      }
      if (substep == 1) {
        if (d.screens.any((s) => s.features.isEmpty)) {
          message('Add at least one feature to every screen.');
          return;
        }
        c.change(() {
          for (final screen in d.screens.where((s) => !s.generated)) {
            seedStudioLayout(
              screen,
              preserveExisting: screen.properties.isNotEmpty,
            );
          }
        });
        setState(() => substep = 2);
        return;
      }
    }
    if (widget.step == 6 &&
        d.rules.any(
          (r) =>
              r.action == 'Navigate' && !d.screens.any((s) => s.id == r.target),
        )) {
      message('One navigation action has no valid destination.');
      return;
    }

    final projectId = widget.projectId;
    final currentStep = widget.step;
    final nextStep = (currentStep + 1).clamp(1, 8).toInt();

    setState(() => nextBusy = true);

    final saved = await c.save(
      ref.read(apiClientProvider),
      advanceToStep: currentStep <= d.highestStep ? nextStep : d.highestStep,
    );

    if (!mounted) return;
    setState(() => nextBusy = false);

    if (widget.projectId != projectId ||
        widget.step != currentStep ||
        !identical(studioFor(projectId), c)) {
      return;
    }

    if (!saved) {
      message('Save failed. Please retry.');
      return;
    }

    if (nextStep > c.draft.highestStep) {
      message('Complete the previous steps before continuing.');
      return;
    }

    context.go('/projects/$projectId/studio/$nextStep');
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(studioBuilderLabel(context, text))));
  }

  Widget navigation(
    StudioController c, {
    bool hideNext = false,
    String? nextTitle,
  }) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          onPressed:
              nextBusy || c.saving
                  ? null
                  : () {
                    if (widget.step == 1) {
                      context.go('/projects/${widget.projectId}/studio/input');
                    } else if (widget.step == 2 && substep > 0) {
                      setState(() => substep--);
                    } else {
                      context.go(
                        '/projects/${widget.projectId}/studio/${widget.step - 1}',
                      );
                    }
                  },
          icon: const Icon(Icons.arrow_back_rounded, size: 18),
          label: Text(studioBuilderLabel(context, 'Back')),
        ),
        OutlinedButton.icon(
          onPressed:
              nextBusy || c.saving || c.draft.approved
                  ? null
                  : () async {
                    final projectId = widget.projectId;
                    final step = widget.step;
                    final ok = await c.save(ref.read(apiClientProvider));
                    if (mounted &&
                        widget.projectId == projectId &&
                        widget.step == step &&
                        identical(studioFor(projectId), c)) {
                      message(
                        ok
                            ? 'Draft saved successfully'
                            : 'Save failed. Export a draft ZIP to keep a copy.',
                      );
                    }
                  },
          icon: const Icon(Icons.cloud_upload_outlined, size: 18),
          label: Text(studioBuilderLabel(context, 'Save draft')),
        ),
        if (!hideNext)
          FilledButton.icon(
            onPressed: nextBusy || c.saving ? null : () => next(c),
            icon: const Icon(Icons.arrow_forward_rounded, size: 18),
            label: Text(
              studioBuilderLabel(context,
                nextBusy ? 'Saving...' : nextTitle ?? 'Save & continue',
              ),
            ),
          ),
      ],
    ),
  );
  @override
  Widget build(BuildContext context) => _buildBuilder(context);
}
