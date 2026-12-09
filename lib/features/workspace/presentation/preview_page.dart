import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_shell.dart';
import '../../../app/widgets.dart';
import '../application/workspace_providers.dart';
import 'simulated_preview.dart';
import 'revision_history_panel.dart';

class ProjectPreviewPage extends ConsumerWidget {
  const ProjectPreviewPage({super.key, required this.projectId});
  final String projectId;

  void _maximize(BuildContext context, Map<String, dynamic> blueprint,
      List<Map<String, dynamic>> rules) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            title: Text(uiText(context, 'Full design preview', 'முழுமையான வடிவமைப்பு முன்னோட்டம்')),
            leading: IconButton(
              tooltip: uiText(context, 'Close full preview', 'முழு முன்னோட்டத்தை மூடு'),
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: SafePreview(blueprint: blueprint, interactionRules: rules),
            ),
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context, WidgetRef ref) => AppShell(
    pageTitle: uiText(context, 'Simulated Preview', 'உருவக முன்னோட்டம்'),
    projectId: projectId,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageIntro(
          eyebrow: uiText(context, 'Design / Preview', 'வடிவமைப்பு / முன்னோட்டம்'),
          title: uiText(context, 'Test your connected design', 'இணைக்கப்பட்ட வடிவமைப்பைச் சரிபார்க்கவும்'),
          subtitle: uiText(context, 'All interactions are simulated locally. No customer transactions are possible.', 'அனைத்துச் செயல்களும் உள்ளூரில் உருவகப்படுத்தப்படுகின்றன. உண்மையான வாடிக்கையாளர் பரிவர்த்தனைகள் நடைபெறாது.'),
        ),
        const SizedBox(height: 19),
        RevisionHistoryPanel(
          key: ValueKey('revision-history-$projectId'),
          projectId: projectId,
        ),
        const SizedBox(height: 19),
        ref
            .watch(workspaceProvider(projectId))
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error:
                  (e, _) => InlineError(
                    '$e',
                    onRetry: () => ref.invalidate(workspaceProvider(projectId)),
                  ),
              data: (workspace) {
                final blueprint = workspace.fields('blueprint');
                final visualDraft = workspace.fields('visualEditorDraft');

                final hasCanonical = blueprint['screens'] is List;
                final hasVisualDraft = visualDraft['screens'] is List;

                return hasCanonical || hasVisualDraft
                    ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            key: const ValueKey('maximize-project-preview'),
                            onPressed: () => _maximize(context,
                              hasVisualDraft ? visualDraft : blueprint,
                              workspace.items('interactions')),
                            icon: const Icon(Icons.fullscreen),
                            label: Text(uiText(context, 'Full preview', 'முழு முன்னோட்டம்')),
                          ),
                        ),
                        if (hasVisualDraft) ...[
                          const LocalizedSectionTitle(
                            'Saved visual draft',
                            subtitle:
                                'Local simulation only. Not the approved Blueprint.',
                          ),
                          const SizedBox(height: 12),
                          SafePreview(
                            key: const ValueKey('saved-visual-preview'),
                            blueprint: visualDraft,
                            interactionRules: workspace.items('interactions'),
                          ),
                        ],
                        if (hasCanonical) ...[
                          const SizedBox(height: 20),
                          const LocalizedSectionTitle(
                            'Canonical Blueprint',
                            subtitle:
                                'Server-generated design. Approval is a separate action.',
                          ),
                          const SizedBox(height: 12),
                          SafePreview(
                            key: const ValueKey('canonical-preview'),
                            blueprint: blueprint,
                          ),
                        ],
                      ],
                    )
                    : SurfaceCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            uiText(context, 'No local preview is saved yet. Open Builder Step 07 to generate one.', 'உள்ளூர் முன்னோட்டம் இன்னும் சேமிக்கப்படவில்லை. ஒன்றை உருவாக்க வடிவமைப்புப் படி 07 ஐத் திறக்கவும்.'),
                          ),
                          const SizedBox(height: 15),
                          FilledButton(
                            onPressed:
                                () => context.go(
                                  '/projects/$projectId/builder/7',
                                ),
                            child: const LocalizedUiText('Open UI Studio'),
                          ),
                        ],
                      ),
                    );
              },
            ),
      ],
    ),
  );
}
