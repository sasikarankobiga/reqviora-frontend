part of 'studio_builder.dart';

extension _StudioBuilderView on _StudioBuilderPageState {
  Widget _buildBuilder(BuildContext context) {
    final c = studioFor(widget.projectId);
    final step = widget.step.clamp(1, 8).toInt();
    return StudioShell(
      projectId: widget.projectId,
      title: 'Builder  /  ${studioSteps[step - 1]}',
      step: step,
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          if (c.loading || !c.loaded) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(66),
                child: CircularProgressIndicator(),
              ),
            );
          }
          if (step == 2 &&
              !c.draft.approved &&
              !c.saving &&
              !c.draft.screenSuggestionsShown &&
              c.draft.screens.isEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) c.ensureSuggestedScreens();
            });
          }
          Widget content = switch (step) {
            1 => StudioIdentityPanel(controller: c),
            2 => Column(
              children: [
                _screens(c),
                if (substep != 2) ...[
                  const SizedBox(height: 12),
                  StudioAiPrompt(
                    key: ValueKey('studio-ai-${c.projectId}'),
                    controller: c,
                  ),
                ],
              ],
            ),
            3 => StudioThemePanel(controller: c),
            4 => StudioBrandAssets(controller: c),
            5 => StudioPackLibrary(controller: c),
            6 => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                StudioVisualCanvas(controller: c),
                const SizedBox(height: 14),
                StudioInteractionsV10(controller: c),
              ],
            ),
            7 => StudioDesignWorkspace(
              controller: c,
              onContinue: () => next(c),
            ),
            _ => StudioReviewPage(projectId: widget.projectId, controller: c),
          };
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  studioTag(studioStepProgress(context, step)),
                  Text(
                    studioJourneyProgress(context, step),
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('studio-step-preview'),
                    onPressed: () => showStudioPreview(context, c, step),
                    icon: const Icon(Icons.visibility_outlined, size: 17),
                    label: Text(studioBuilderLabel(context, 'Live preview')),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              heading(
                studioStepHeading(context, step),
                subtitle:
                    studioBuilderLabel(context, const [
                      'Define audience, identity, scope and project requirements.',
                      'Screens → features → summary.',
                      'Choose project-only colours, light or dark mode and typography.',
                      'Manage the project logo, illustrations and brand images.',
                      'Choose component styles and navigation placement.',
                      'Connect screens and configure component behaviors.',
                      'Edit complete mockups, layers, properties and action routes.',
                      'Review each section, validate and export project references.',
                    ][step - 1]),
              ),
              if (step != 2 && step < 7 && c.canUseServerAi)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    icon: const Icon(Icons.auto_awesome, size: 17),
                    label: Text(studioBuilderLabel(context, 'Gemini suggestions')),
                    onPressed:
                        () => showDialog<void>(
                          context: context,
                          builder:
                              (ctx) => Dialog(
                                child: SizedBox(
                                  width: 580,
                                  child: SingleChildScrollView(
                                    child: StudioAiPrompt(
                                      controller: c,
                                      step: step,
                                    ),
                                  ),
                                ),
                              ),
                        ),
                  ),
                ),
              if (c.draft.approved)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(studioBuilderLabel(context, 'Approved revision — read-only.')),
                ),
              const SizedBox(height: 22),
              if (step >= 3 &&
                  step <= 6 &&
                  MediaQuery.sizeOf(context).width >= 1360)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              content,
                              const SizedBox(height: 12),
                              StudioStepHealth(controller: c, step: step),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      SizedBox(
                        width: 320,
                        child: SingleChildScrollView(
                          child: StudioLivePreview(
                            controller: c,
                            interactive: step == 6,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else if (step >= 3 && step <= 6)
                Column(
                  children: [
                    content,
                    const SizedBox(height: 12),
                    StudioLivePreview(controller: c, interactive: step == 6),
                    const SizedBox(height: 12),
                    StudioStepHealth(controller: c, step: step),
                  ],
                )
              else
                content,
              if (step < 7)
                navigation(
                  c,
                  nextTitle:
                      step == 2 && substep == 0
                          ? 'Continue: features'
                          : step == 2 && substep == 1
                          ? 'Continue: summary'
                          : null,
                ),
            ],
          );
        },
      ),
    );
  }
}
