import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/widgets.dart';
import '../../../core/config/app_config.dart';
import '../../projects/data/demo_projects_repository.dart';
import '../../../core/frontend_identity/frontend_identity.dart';
import '../../projects/data/project_members_repository.dart';
import '../application/workspace_providers.dart';
import '../domain/project_edit_policy.dart';
import 'authoring_page.dart';

/// Frontend permission presentation.
/// All actual authorization remains enforced by the backend.
class ProjectWriteGate extends ConsumerWidget {
  const ProjectWriteGate({
    super.key,
    required this.projectId,
    required this.child,
    this.ownerOnly = false,
  });

  final String projectId;
  final Widget child;
  final bool ownerOnly;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (isLocalDemo) {
      if (!frontendIdentity.signedIn ||
          DemoProjectsRepository().lookup(projectId) == null) {
        return Center(child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.lock_outline, size: 36),
            const SizedBox(height: 13),
            Text(uiText(context, 'Project not available to this account.', 'இந்தக் கணக்கிற்கு திட்டம் கிடைக்கவில்லை.')),
            TextButton(onPressed: () => context.go('/projects'),
              child: Text(uiText(context, 'Back to My Projects', 'எனது திட்டங்களுக்குத் திரும்பு'))),
          ]),
        ));
      }
      return child;
    }
    final role =
        isLocalDemo
            ? const AsyncData<ProjectMemberRole?>(ProjectMemberRole.owner)
            : ref.watch(builderMemberRoleProvider(projectId));

    return role.when(
      skipLoadingOnRefresh: false,
      loading: () => const Center(child: CircularProgressIndicator()),
      error:
          (error, stack) => InlineError(
            uiText(context, 'Unable to verify project permissions.', 'திட்ட அனுமதிகளை உறுதிப்படுத்த முடியவில்லை.'),
            onRetry: () => ref.invalidate(builderMemberRoleProvider(projectId)),
          ),
      data: (memberRole) {
        if (memberRole == null) {
          return InlineError(uiText(context, 'Project membership could not be verified.', 'திட்ட உறுப்பினர் நிலையை உறுதிப்படுத்த முடியவில்லை.'));
        }

        return ref
            .watch(workspaceProvider(projectId))
            .when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error:
                  (error, stack) => InlineError(
                    uiText(context, 'Unable to load project permissions and draft.', 'திட்ட அனுமதிகளையும் வரைவையும் ஏற்ற முடியவில்லை.'),
                    onRetry: () => ref.invalidate(workspaceProvider(projectId)),
                  ),
              data: (workspace) {
                final policy = ProjectEditPolicy(
                  role: memberRole,
                  approved: workspace.isApproved,
                );

                final allowed =
                    policy.canEdit &&
                    (!ownerOnly || memberRole == ProjectMemberRole.owner);

                if (allowed) return child;

                return SurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const LocalizedSectionTitle('Read-only workspace'),
                      const SizedBox(height: 12),
                      Text(
                        workspace.isApproved
                            ? uiText(context, 'Approved drafts cannot be edited.', 'அங்கீகரிக்கப்பட்ட வரைவுகளைத் திருத்த முடியாது.')
                            : uiText(context, 'Your role does not permit this editing operation.', 'இந்தத் திருத்தச் செயலுக்கு உங்கள் பங்கு அனுமதிக்கவில்லை.'),
                      ),
                      const SizedBox(height: 12),
                      Text(uiText(context, 'Project: ${workspace.projectName}', 'திட்டம்: ${workspace.projectName}')),
                      Text(uiText(context, 'Role: ${memberRole.apiValue}', 'பங்கு: ${memberRole.apiValue}')),
                      Text(uiText(context, 'Draft version: ${workspace.version}', 'வரைவுப் பதிப்பு: ${workspace.version}')),
                      const SizedBox(height: 16),
                      OutlinedButton(
                        onPressed:
                            () => context.go('/projects/$projectId/overview'),
                        child: const LocalizedUiText(
                          'Back to project overview',
                        ),
                      ),
                      OutlinedButton(
                        onPressed:
                            () => context.go('/projects/$projectId/preview'),
                        child: const LocalizedUiText('Open preview'),
                      ),
                    ],
                  ),
                );
              },
            );
      },
    );
  }
}
