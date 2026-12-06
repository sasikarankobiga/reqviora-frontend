import '../../../core/config/app_config.dart';
import '../../../core/frontend_identity/frontend_identity.dart';
import '../../../l10n/language_settings.dart';
import 'package:flutter/material.dart';
import '../../../core/auth/auth_session.dart';
import '../data/project_members_repository.dart';
import '../domain/project.dart';
import 'project_members_access.dart';

bool canEditProjectMetadata(ProjectDraft draft) {
  // Local demo projects use account-scoped local storage.
  // Production permissions always require backend ownership.
  if (isLocalDemo) {
    return frontendIdentity.signedIn && draft.projectId.startsWith('local-');
  }
  if (!authSession.authenticated) return false;

  final owner = draft.ownerId;
  final actor =
      authSession.browserUserId ?? projectMemberActorId(authSession.token);

  return owner != null &&
      actor != null &&
      isProjectMemberGuid(owner) &&
      isProjectMemberGuid(actor) &&
      owner.toLowerCase() == actor.toLowerCase();
}

Widget? buildProjectMetadataEditAction(
  BuildContext context,
  ProjectDraft draft,
  VoidCallback onEdit,
) {
  if (!canEditProjectMetadata(draft)) return null;

  return OutlinedButton.icon(
    key: const ValueKey('edit-project'),
    onPressed: onEdit,
    icon: const Icon(Icons.edit_outlined),
    label: Text(uiText(context, 'Edit project', 'திட்டத்தைத் திருத்து')),
  );
}
