part of 'reqviora_app.dart';

final appRouter = GoRouter(
  initialLocation: '/projects',
  refreshListenable: Listenable.merge([authSession, frontendIdentity]),

  redirect: (_, state) {
    if (isLocalDemo) {
      final path = state.matchedLocation;
      final publicPage =
          path == '/login' ||
          path == '/register' ||
          path == '/forgot-password' ||
          path == '/reset-password' ||
          path == '/verify-email' ||
          path == '/policies' ||
          path.startsWith('/policies/');
      if (!frontendIdentity.signedIn && !publicPage) {
        return '/login';
      }
      if (frontendIdentity.signedIn &&
          (path == '/login' ||
              path == '/register' ||
              path == '/verify-email')) {
        return '/projects';
      }
      if (path == '/security/mfa' ||
          path == '/confirm-email-change' ||
          path == '/project-invitations/respond') {
        return '/settings';
      }
      if (path.startsWith('/projects/') && path.endsWith('/billing')) {
        return '/projects/${state.pathParameters['id']}/studio/settings';
      }
      if (path.startsWith('/projects/') && path.endsWith('/preview')) {
        return '/projects/${state.pathParameters['id']}/studio/7';
      }
      if (path == '/administration' || path == '/ai-jobs') {
        return '/projects';
      }
      return null;
    }

    final invitationResponse =
        state.matchedLocation == '/project-invitations/respond';

    if (!authSession.authenticated && invitationResponse) {
      pendingInvitationResponse.capture(
        state.uri.queryParameters['token'] ?? '',
      );
      return '/login?invitation=1';
    }

    final signInPages =
        state.matchedLocation == '/login' ||
        state.matchedLocation == '/register';

    final publicAuth =
        signInPages ||
        state.matchedLocation == '/forgot-password' ||
        state.matchedLocation == '/reset-password' ||
        state.matchedLocation == '/verify-email' ||
        state.matchedLocation == '/confirm-email-change' ||
        state.fullPath == '/policies' ||
        state.fullPath == '/policies/:policyId';

    if (!authSession.authenticated && !publicAuth) {
      return Uri(
        path: '/login',
        queryParameters: {'from': state.uri.toString()},
      ).toString();
    }

    if (authSession.authenticated && signInPages) {
      final invitationToken = pendingInvitationResponse.take();
      if (invitationToken != null) {
        return Uri(
          path: '/project-invitations/respond',
          queryParameters: {'token': invitationToken},
        ).toString();
      }
      return safeLocalDestination(state.uri.queryParameters['from']) ??
          '/projects';
    }

    return null;
  },

  routes: [
    GoRoute(path: '/', redirect: (_, _) => '/projects'),
    GoRoute(
      path: '/policies',
      builder: (_, _) => const PolicyCenterPage(),
      routes: [
        GoRoute(
          path: ':policyId',
          builder: (_, state) =>
              PolicyCenterPage(policyId: state.pathParameters['policyId']),
        ),
      ],
    ),
    GoRoute(
      path: '/admin',
      builder: (_, _) =>
          isLocalDemo ? const StudioAdminPreviewPage() : const AdminPage(),
    ),

    GoRoute(
      path: '/admin/mcp-grants',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminMcpGrantsPage(),
    ),

    GoRoute(
      path: '/admin/export-diagnostics',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AdminExportDiagnosticsPage(),
    ),

    GoRoute(path: '/projects', builder: (_, _) => const ProjectsPage()),
    GoRoute(path: '/settings', builder: (_, _) => const GlobalSettingsPage()),
    GoRoute(path: '/privacy', builder: (_, _) => const PrivacyCenterPage()),

    GoRoute(
      path: '/projects/new',
      builder: (_, _) => const StudioCreateProjectPage(),
    ),
    GoRoute(
      path: '/projects/:id/studio/input',
      builder: (_, state) {
        final id = state.pathParameters['id']!;
        return Scaffold(
          body: ProjectWriteGate(
            projectId: id,
            ownerOnly: true,
            child: StudioIntakePage(projectId: id),
          ),
        );
      },
    ),
    GoRoute(
      path: '/projects/:id/studio/settings',
      builder: (_, state) {
        final id = state.pathParameters['id']!;
        return Scaffold(
          body: ProjectWriteGate(
            projectId: id,
            child: StudioSettingsPage(projectId: id),
          ),
        );
      },
    ),
    GoRoute(
      path: '/projects/:id/studio/:step',
      builder: (_, state) {
        final id = state.pathParameters['id']!;
        final step = (int.tryParse(state.pathParameters['step'] ?? '') ?? 1)
            .clamp(1, 8)
            .toInt();
        return Scaffold(
          body: ProjectWriteGate(
            projectId: id,
            ownerOnly: step == 2,
            child: StudioBuilderPage(projectId: id, step: step),
          ),
        );
      },
    ),

    GoRoute(
      path: '/projects/:id/overview',
      redirect: (_, state) => isLocalDemo
          ? '/projects/${state.pathParameters['id']}/studio/input'
          : null,
      builder: (_, state) =>
          ProjectOverviewPage(projectId: state.pathParameters['id']!),
    ),

    GoRoute(
      path: '/project-invitations/respond',
      builder: (_, state) => ProjectInvitationResponsePage(
        token: state.uri.queryParameters['token'] ?? '',
      ),
    ),

    GoRoute(
      path: '/projects/:id/billing',
      builder: (_, state) =>
          BillingPage(projectId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/projects/:id/ai-usage',
      builder: (_, state) =>
          ProjectAiUsagePage(projectId: state.pathParameters['id']!),
    ),

    // Legacy deep links remain valid without exposing duplicate standalone pages.
    GoRoute(
      path: '/projects/:id/sources',
      redirect: (_, state) => isLocalDemo
          ? '/projects/${state.pathParameters['id']}/studio/input'
          : null,
      builder: (_, state) {
        final id = state.pathParameters['id']!;
        return Scaffold(
          body: ProjectWriteGate(
            projectId: id,
            ownerOnly: true,
            child: InputStudioPage(projectId: id),
          ),
        );
      },
    ),
    GoRoute(
      path: '/projects/:id/review-input',
      redirect: (_, state) => isLocalDemo
          ? '/projects/${state.pathParameters['id']}/studio/2'
          : null,
      builder: (_, state) {
        final id = state.pathParameters['id']!;
        return Scaffold(
          body: ProjectWriteGate(
            projectId: id,
            ownerOnly: true,
            child: InputReviewPage(projectId: id),
          ),
        );
      },
    ),

    GoRoute(
      path: '/projects/:id/builder/:step',
      redirect: (_, state) => isLocalDemo
          ? '/projects/${state.pathParameters['id']}/studio/${(int.tryParse(state.pathParameters['step'] ?? '1') ?? 1).clamp(1, 8)}'
          : null,
      builder: (_, state) => BuilderPage(
        projectId: state.pathParameters['id']!,
        step: int.tryParse(state.pathParameters['step'] ?? '1') ?? 1,
      ),
    ),

    GoRoute(
      path: '/projects/:id/preview',
      builder: (_, state) =>
          ProjectPreviewPage(projectId: state.pathParameters['id']!),
    ),

    GoRoute(
      path: '/login',
      builder: (_, state) => isLocalDemo
          ? const FrontendAuthPage(mode: 'login')
          : AuthPage(
              showRegistrationSuccess:
                  state.uri.queryParameters['registered'] == '1',
              postSignInPath: safeLocalDestination(
                state.uri.queryParameters['from'],
              ),
            ),
    ),

    GoRoute(
      path: '/register',
      builder: (_, _) => isLocalDemo
          ? const FrontendAuthPage(mode: 'register')
          : const AuthPage(register: true),
    ),

    GoRoute(
      path: '/forgot-password',
      builder: (_, _) => isLocalDemo
          ? const FrontendAuthPage(mode: 'forgot')
          : const AccountSecurityPage(action: AccountAction.forgotPassword),
    ),

    GoRoute(
      path: '/reset-password',
      builder: (_, state) => isLocalDemo
          ? const FrontendAuthPage(mode: 'reset')
          : AccountSecurityPage(
              action: AccountAction.resetPassword,
              token: state.uri.queryParameters['token'] ?? '',
            ),
    ),

    GoRoute(
      path: '/verify-email',
      builder: (_, state) => isLocalDemo
          ? const FrontendAuthPage(mode: 'verify')
          : AccountSecurityPage(
              action: AccountAction.verifyEmail,
              token: verificationTokenFromUri(state.uri),
            ),
    ),

    GoRoute(
      path: '/account',
      builder: (_, _) => isLocalDemo
          ? const FrontendProfilePage()
          : const AccountProfilePage(),
    ),

    GoRoute(
      path: '/ai-jobs',
      redirect: (_, _) => isLocalDemo ? '/projects' : null,
      builder: (_, _) => const AiJobPage(),
    ),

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

    GoRoute(
      path: '/confirm-email-change',
      builder: (_, state) => AccountProfilePage(
        confirmChange: true,
        token: state.uri.queryParameters['token'] ?? '',
      ),
    ),

    GoRoute(
      path: '/security/mfa',
      builder: (_, _) =>
          const AccountSecurityPage(action: AccountAction.setupMfa),
    ),
  ],
);
