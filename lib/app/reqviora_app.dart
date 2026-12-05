import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/projects/application/projects_providers.dart';
import '../features/administration/data/repositories/admin_mfa_repository.dart';
import '../features/administration/presentation/pages/admin_mfa_enrollment_page.dart';

import '../features/background_jobs/presentation/pages/ai_job_page.dart';
import '../features/projects/presentation/projects_page.dart';
import '../features/projects/presentation/project_overview_page.dart';
import '../features/builder/presentation/builder_page.dart';
import '../features/settings/presentation/global_settings_page.dart';
import '../features/projects/presentation/project_invitation_response_page.dart';
import '../features/billing/presentation/billing_page.dart';
import '../features/prebuilder/presentation/prebuilder_pages.dart';
import '../features/privacy/presentation/policy_pages.dart';
import '../features/privacy/presentation/privacy_center_page.dart';
import '../features/ai_usage/presentation/project_ai_usage_page.dart';

import 'theme.dart';

import '../l10n/app_localizations.dart';
import '../l10n/language_settings.dart';

import '../core/auth/auth_session.dart';
import '../core/config/app_config.dart';
import '../core/frontend_identity/frontend_identity.dart';
import '../core/frontend_identity/frontend_auth_page.dart';
import '../core/frontend_identity/frontend_profile_page.dart';

import '../features/auth/presentation/auth_page.dart';
import '../features/auth/presentation/account_security_pages.dart';
import '../features/auth/presentation/account_profile_page.dart';
import '../features/auth/domain/verification_link.dart';

import '../features/administration/presentation/pages/admin_page.dart';
import '../features/administration/presentation/pages/admin_dashboard_page.dart';
import '../features/administration/presentation/pages/admin_export_diagnostics_page.dart';
import '../features/administration/presentation/pages/admin_mcp_grants_page.dart';
import '../features/administration/presentation/pages/validation_health_page.dart';
import '../features/administration/presentation/pages/ai_queue_monitoring_page.dart';
import '../features/administration/presentation/pages/admin_profile_sessions_page.dart';
import '../features/administration/presentation/pages/admin_billing_page.dart';
import '../features/administration/presentation/pages/admin_settings_incidents_page.dart';
import '../features/administration/presentation/pages/admin_privacy_page.dart';
import '../features/administration/presentation/pages/admin_ai_usage_page.dart';
import '../features/administration/presentation/pages/admin_reconciliation_page.dart';
import '../features/administration/presentation/pages/admin_storage_review_page.dart';

import '../features/workspace/presentation/preview_page.dart';
import '../features/workspace/presentation/project_write_gate.dart';
import '../features/studio_v7/presentation/studio_intake.dart';
import '../features/studio_v7/presentation/studio_builder.dart';
import '../features/studio_v7/presentation/studio_settings.dart';
import '../features/studio_v7/presentation/studio_project_setup.dart';
import '../features/studio_v7/presentation/studio_admin_preview.dart';
part 'reqviora_router.dart';
part 'reqviora_admin_routes.dart';
part 'reqviora_auth_routes.dart';

String? safeLocalDestination(String? candidate) {
  if (candidate == null ||
      candidate.isEmpty ||
      !candidate.startsWith('/') ||
      candidate.contains('\\')) {
    return null;
  }
  final uri = Uri.tryParse(candidate);
  if (uri == null ||
      uri.hasScheme ||
      uri.hasAuthority ||
      uri.hasFragment ||
      candidate.startsWith('//')) {
    return null;
  }

  final path = uri.path;
  final authenticatedRoute =
      path == '/projects' ||
      path.startsWith('/projects/') ||
      path == '/account' ||
      path == '/privacy' ||
      path == '/settings' ||
      path == '/security/mfa' ||
      path == '/ai-jobs' ||
      path == '/admin' ||
      path.startsWith('/admin/') ||
      path == '/administration' ||
      path.startsWith('/administration/');
  if (!authenticatedRoute) return null;

  return uri.toString();
}

class ReqvioraApp extends StatelessWidget {
  const ReqvioraApp({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Locale>(
    valueListenable: appLocale,
    builder: (context, locale, _) => MaterialApp.router(
      title: 'REQVIORA · Design Workspace',
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      routerConfig: appRouter,
      locale: effectiveAppLocale(
        locale,
        WidgetsBinding.instance.platformDispatcher.locales,
      ),
      supportedLocales: supportedAppLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
    ),
  );
}
