import '../../mcp_integration/presentation/widgets/mcp_handoff_dialog.dart';
import '../../mcp_integration/presentation/widgets/mcp_grants_button.dart';
import '../../billing/presentation/billing_button.dart';
import 'project_invitations_button.dart';
import 'project_members_access.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/app_shell.dart';
import '../../../core/auth/auth_session.dart';
import '../../../app/theme.dart';
import '../../../app/widgets.dart';
import '../../../l10n/language_settings.dart';
import 'project_error_messages.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';

part 'project_overview_edit_dialog.dart';

class ProjectOverviewPage extends ConsumerWidget {
  const ProjectOverviewPage({super.key, required this.projectId});
  final String projectId;
  @override
  Widget build(BuildContext context, WidgetRef ref) => AppShell(
    pageTitle: localizedLabel(context, 'Project / Overview'),
    projectId: projectId,
    child: ref
        .watch(projectDraftProvider(projectId))
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (e, _) => InlineError(
                projectErrorMessage(context, e),
                onRetry: () => ref.invalidate(projectDraftProvider(projectId)),
              ),
          data: (draft) => _Contents(draft: draft),
        ),
  );
}

class _Contents extends ConsumerWidget {
  const _Contents({required this.draft});
  final ProjectDraft draft;

  Future<void> _edit(BuildContext context, WidgetRef ref) async {
    final generation = authSession.generation;
    final values = await showDialog<_ProjectEdit>(
      context: context,
      builder: (_) => _EditProjectDialog(draft: draft),
    );
    if (values == null ||
        !context.mounted ||
        generation != authSession.generation) {
      return;
    }

    try {
      await ref
          .read(projectsRepositoryProvider)
          .update(
            projectId: draft.projectId,
            name: values.name,
            description: values.description,
            category: values.category,
          );
      if (!context.mounted || generation != authSession.generation) return;
      ref.invalidate(projectsProvider);
      ref.invalidate(projectDraftProvider(draft.projectId));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              uiText(
                context,
                'Project metadata updated by the backend.',
                'திட்ட விவரங்கள் பின்தளத்தால் புதுப்பிக்கப்பட்டன.',
              ),
            ),
          ),
        );
      }
    } catch (_) {
      if (context.mounted && generation == authSession.generation) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              uiText(
                context,
                'Project update failed. Refresh and retry.',
                'திட்டப் புதுப்பிப்பு தோல்வியடைந்தது. புதுப்பித்து மீண்டும் முயலவும்.',
              ),
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      PageIntro(
        eyebrow: localizedLabel(context, 'Project workspace'),
        title: draft.name,
        subtitle:
            draft.description.isEmpty
                ? uiText(
                  context,
                  'Your project is ready for the guided design process.',
                  'உங்கள் திட்டம் வழிகாட்டப்பட்ட வடிவமைப்பிற்குத் தயாராக உள்ளது.',
                )
                : draft.description,
        action: OutlinedButton.icon(
          key: const ValueKey('edit-project'),
          onPressed: () => _edit(context, ref),
          icon: const Icon(Icons.edit_outlined),
          label: Text(uiText(context, 'Edit project', 'திட்டத்தைத் திருத்து')),
        ),
      ),
      const SizedBox(height: 18),
      Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          SmallLabel(
            uiText(context, 'DRAFT · EDITABLE', 'வரைவு · திருத்தக்கூடியது'),
          ),
          SmallLabel('Version ${draft.version}', color: AppColors.blue),
          ...draft.targets.map(
            (t) => SmallLabel(t.toUpperCase(), color: AppColors.muted),
          ),
        ],
      ),
      const SizedBox(height: 20),
      ProjectMembersButton(projectId: draft.projectId),
      const SizedBox(height: 10),
      ProjectInvitationsButton(projectId: draft.projectId),
      const SizedBox(height: 10),
      McpHandoffButton(projectId: draft.projectId),
      const SizedBox(height: 10),
      McpGrantsButton(projectId: draft.projectId),
      const SizedBox(height: 10),
      ProjectBillingButton(projectId: draft.projectId),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () => context.go('/projects/${draft.projectId}/ai-usage'),
        icon: const Icon(Icons.data_usage_outlined),
        label: Text(uiText(context, 'Project AI usage', 'திட்ட AI பயன்பாடு')),
      ),
      const SizedBox(height: 24),
      LayoutBuilder(
        builder: (context, size) {
          final tiles = <Widget>[
            FeatureTile(
              icon: Icons.file_upload_outlined,
              title: localizedLabel(context, 'Input Studio'),
              subtitle: uiText(
                context,
                'Documents · Tamil/English voice · Text · Manual',
                'ஆவணங்கள் · தமிழ்/ஆங்கிலக் குரல் · உரை · கைமுறை',
              ),
              label: uiText(
                context,
                'Text and document input',
                'உரை மற்றும் ஆவண உள்ளீடு',
              ),
              onTap: () => context.go('/projects/${draft.projectId}/sources'),
            ),
            FeatureTile(
              icon: Icons.fact_check_outlined,
              title: localizedLabel(context, 'Requirements Review'),
              subtitle: uiText(
                context,
                'Local-rule suggestions and human review',
                'உள்ளூர் விதி பரிந்துரைகள் மற்றும் மனித மதிப்பாய்வு',
              ),
              label: uiText(
                context,
                'Local review available',
                'உள்ளூர் மதிப்பாய்வு கிடைக்கிறது',
              ),
              onTap:
                  () => context.go('/projects/${draft.projectId}/review-input'),
            ),
            FeatureTile(
              icon: Icons.layers_outlined,
              title: localizedLabel(context, '8-Step Builder'),
              subtitle: uiText(
                context,
                'Plan screens, design UI and review',
                'திரைகளைத் திட்டமிட்டு வடிவமைத்து மதிப்பாய்வு செய்யவும்',
              ),
              label: uiText(
                context,
                'Draft editor available',
                'வரைவு திருத்தி கிடைக்கிறது',
              ),
              active: true,
              onTap: () => context.go('/projects/${draft.projectId}/builder/1'),
            ),
          ];
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children:
                tiles
                    .map(
                      (w) => SizedBox(
                        width:
                            size.maxWidth >= 870
                                ? (size.maxWidth - 28) / 3
                                : size.maxWidth >= 560
                                ? (size.maxWidth - 14) / 2
                                : size.maxWidth,
                        child: w,
                      ),
                    )
                    .toList(),
          );
        },
      ),
      const SizedBox(height: 26),
      SurfaceCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionTitle(
              localizedLabel(context, 'Builder journey'),
              subtitle: uiText(
                context,
                'Your approved eight-stage workflow.',
                'உங்கள் அங்கீகரிக்கப்பட்ட எட்டு படி செயல்முறை.',
              ),
              trailing: FilledButton.icon(
                onPressed:
                    () => context.go('/projects/${draft.projectId}/builder/1'),
                icon: const Icon(Icons.arrow_forward, size: 17),
                label: Text(localizedLabel(context, 'Continue')),
              ),
            ),
            const SizedBox(height: 17),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: const LinearProgressIndicator(
                value: .125,
                minHeight: 8,
                backgroundColor: Color(0xFFEEEAFB),
                color: AppColors.purple,
              ),
            ),
            const SizedBox(height: 18),
            Wrap(
              spacing: 8,
              runSpacing: 9,
              children: [
                for (var i = 1; i <= 8; i++)
                  SmallLabel(
                    'Step $i',
                    color: i == 1 ? AppColors.purple : AppColors.muted,
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 17),
      SurfaceCard(
        color: Color(0xFFFFFCF2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, color: Color(0xFFB88225)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                uiText(
                  context,
                  'Project drafts, input intelligence, the eight-step Builder, validation, approval and official export use authenticated backend contracts. Provider-backed operations still require configured services.',
                  'திட்ட வரைவுகள், உள்ளீட்டு நுண்ணறிவு, எட்டு படி வடிவமைப்பு, சரிபார்ப்பு, அங்கீகாரம் மற்றும் அதிகாரப்பூர்வ ஏற்றுமதி ஆகியவை பாதுகாப்பான பின்தள ஒப்பந்தங்களைப் பயன்படுத்துகின்றன. வழங்குநர் சேவைகளுக்கான அமைப்புகள் தேவை.',
                ),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.ink,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
