part of 'reqviora_app.dart';

List<RouteBase> _administrationRoutes() => [
    GoRoute(
      path: '/administration',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminDashboardPage(),
    ),

    GoRoute(
      path: '/administration/validation-health',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const ValidationHealthPage(),
    ),

    GoRoute(
      path: '/administration/ai-queue',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AiQueueMonitoringPage(),
    ),
    GoRoute(
      path: '/administration/settings-incidents',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminSettingsIncidentsPage(),
    ),

    GoRoute(
      path: '/administration/profile-sessions',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminProfileSessionsPage(),
    ),

    GoRoute(
      path: '/administration/billing',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminBillingPage(),
    ),
    GoRoute(
      path: '/administration/privacy',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminPrivacyPage(),
    ),
    GoRoute(
      path: '/administration/ai-usage',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminAiUsagePage(),
    ),
    GoRoute(
      path: '/administration/reconciliation',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminReconciliationPage(),
    ),
    GoRoute(
      path: '/administration/storage-review',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminStorageReviewPage(),
    ),
];

GoRoute _adminMfaEnrollmentRoute() => GoRoute(
  path: '/admin-mfa',
  builder: (context, state) {
    final credential = verificationTokenFromUri(state.uri);
    return Consumer(
      builder: (context, ref, _) => AdminMfaEnrollmentPage(
        key: state.pageKey,
        repository: AdminMfaRepository(ref.watch(apiClientProvider)),
        initialCredential: credential,
        onReturnToSignIn: () => context.go('/login'),
      ),
    );
  },
);
