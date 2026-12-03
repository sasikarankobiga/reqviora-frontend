import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/auth/auth_session.dart';
import '../core/config/app_config.dart';
import '../core/constants/builder_stages.dart';
import '../core/network/backend_connection.dart';
import '../l10n/language_settings.dart';
import '../core/frontend_identity/frontend_identity.dart';
import '../features/auth/application/auth_providers.dart';
import '../features/auth/presentation/authenticated_identity.dart';
import '../features/privacy/presentation/policy_pages.dart';
import '../features/studio_v7/presentation/studio_project_setup.dart';
import 'project_search_state.dart';
import 'theme.dart';

class AppShell extends StatelessWidget {
  const AppShell({
    super.key,
    required this.pageTitle,
    required this.child,
    this.projectId,
  });
  final String pageTitle;
  final Widget child;
  final String? projectId;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, screen) {
      final desktop = screen.maxWidth > 980;
      return Scaffold(
        backgroundColor: AppColors.background,
        drawer:
            desktop
                ? null
                : Drawer(width: 280, child: _GlobalNav(projectId: projectId)),
        appBar:
            desktop
                ? null
                : AppBar(
                  title: const Text('REQVIORA'),
                  actions: const [
                    Padding(
                      padding: EdgeInsets.only(right: 12),
                      child: AuthenticatedAvatar(),
                    ),
                  ],
                ),
        body: SafeArea(
          child: Row(
            children: [
              if (desktop)
                SizedBox(width: 265, child: _GlobalNav(projectId: projectId)),
              Expanded(
                child: Column(
                  children: [
                    LayoutBuilder(
                      builder:
                          (context, constraints) => _Header(
                            title: pageTitle,
                            width: constraints.maxWidth,
                          ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.all(
                          screen.maxWidth < 720 ? 17 : 32,
                        ),
                        child: Align(
                          alignment: Alignment.topCenter,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 1390),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                child,
                                const SizedBox(height: 28),
                                const PolicyCenterLink(),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.width});
  final String title;
  final double width;
  @override
  Widget build(BuildContext context) => Container(
    height: 77,
    padding: const EdgeInsets.symmetric(horizontal: 26),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: AppColors.line)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title == 'Workspace / Dashboard' ? 'Dashboard' : title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 17,
              color: AppColors.ink,
            ),
          ),
        ),
        if (width > 1080)
          SizedBox(
            width: 355,
            height: 44,
            child: TextField(
              key: const ValueKey('global-project-search'),
              onChanged: (value) {
                projectSearch.value = value;
                if (!GoRouterState.of(context).uri.path.endsWith('/projects')) {
                  context.go('/projects');
                }
              },
              decoration: InputDecoration(
                hintText: 'Search projects, templates, or docs...',
                prefixIcon: const Icon(Icons.search_rounded, size: 21),
                suffixIcon: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 11, horizontal: 8),
                  child: Text(
                    'Ctrl + K',
                    style: TextStyle(color: AppColors.muted, fontSize: 11),
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
              ),
            ),
          ),
        const LanguageSwitcher(),
        const SizedBox(width: 8),
        if (width > 580 && !isLocalDemo && authSession.authenticated)
          IconButton(
            tooltip: 'Administration (authorized accounts only)',
            onPressed: () => context.go('/admin'),
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
        if (width > 460)
          IconButton(
            tooltip: 'Notifications',
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed:
                () => showDialog<void>(
                  context: context,
                  builder:
                      (ctx) => AlertDialog(
                        title: const Text('Notifications'),
                        content: const Text(
                          'Notifications will appear here when enabled. No unread notifications are reported.',
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Close'),
                          ),
                        ],
                      ),
                ),
          ),
        if (width > 460)
          IconButton(
            tooltip: 'Help & docs',
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => context.go('/policies'),
          ),
        if (width > 460)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: SizedBox(height: 30, child: VerticalDivider()),
          ),
        PopupMenuButton<String>(
          tooltip: 'User menu',
          onSelected: (value) async {
            if (value == 'account') context.go('/account');
            if (value == 'projects') context.go('/projects');
            if (value == 'logout') {
              if (isLocalDemo) {
                frontendIdentity.signOut();
              } else {
                try {
                  await ProviderScope.containerOf(
                    context,
                  ).read(authRepositoryProvider).logout();
                } catch (_) {
                  authSession.signOut();
                }
              }
              if (context.mounted) context.go('/login');
            }
          },
          itemBuilder:
              (ctx) => [
                const PopupMenuItem(
                  value: 'projects',
                  child: Text('My projects'),
                ),
                const PopupMenuItem(
                  value: 'account',
                  child: Text('My account'),
                ),
                const PopupMenuItem(value: 'logout', child: Text('Logout')),
              ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AuthenticatedAvatar(radius: 20),
              if (width > 1230) ...[
                const SizedBox(width: 9),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const AuthenticatedName(fallback: 'Creative Builder'),
                    Text(
                      isLocalDemo ? 'Product designer' : 'Product designer',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                      ),
                    ),
                  ],
                ),
                const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}

class _GlobalNav extends ConsumerWidget {
  const _GlobalNav({this.projectId});
  final String? projectId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final path = GoRouterState.of(context).uri.path;
    Widget entry(String title, IconData icon, String destination) {
      final active = path == destination;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Material(
          color: active ? const Color(0xFF7D3FE7) : Colors.transparent,
          borderRadius: BorderRadius.circular(13),
          child: ListTile(
            dense: true,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(13),
            ),
            leading: Icon(icon, color: Colors.white, size: 21),
            title: Text(
              title,
              style: TextStyle(
                color: Colors.white,
                fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                fontSize: 14,
              ),
            ),
            onTap: () {
              if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
                Navigator.pop(context);
              }
              context.go(destination);
            },
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF20204D), Color(0xFF2B205F), Color(0xFF4D2685)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(22, 27, 20, 20),
      child: ListView(
        children: [
          Row(
            children: [
              ColorFiltered(
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
                child: Image.asset(
                  'assets/logos/reqviora-v8-mark.png',
                  width: 39,
                  height: 39,
                ),
              ),
              const SizedBox(width: 9),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'REQVIORA',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.5,
                      ),
                    ),
                    Text(
                      'SECOND BRAIN PROJECT',
                      style: TextStyle(
                        color: Color(0xFFBFB2EC),
                        letterSpacing: 1.3,
                        fontSize: 7.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 38),
          entry(
            uiText(context, 'My Projects', 'எனது திட்டங்கள்'),
            Icons.folder_outlined,
            '/projects',
          ),
          entry('Templates', Icons.layers_outlined, '/projects'),
          if (projectId != null) ...[
            entry(
              'Current project',
              Icons.folder_open_outlined,
              '/projects/$projectId/studio/input',
            ),
            entry(
              uiText(context, '8-Step Builder', '8 படி வடிவமைப்பு'),
              Icons.layers_outlined,
              '/projects/$projectId/studio/1',
            ),
            if (path.contains('/builder/'))
              for (var i = 1; i <= builderStageNames.length; i++)
                entry(
                  '$i. ${localizedStageName(context, i - 1, builderStageNames[i - 1])}',
                  Icons.looks_one_outlined,
                  '/projects/$projectId/builder/$i',
                ),
          ],
          const SizedBox(height: 10),
          entry(
            'Settings',
            Icons.settings_outlined,
            projectId != null
                ? '/projects/$projectId/studio/settings'
                : '/settings',
          ),
          if (!isLocalDemo) ...[
            entry(
              uiText(context, 'My Account', 'எனது கணக்கு'),
              Icons.manage_accounts_outlined,
              '/account',
            ),
            entry(
              'Authenticator MFA setup',
              Icons.shield_outlined,
              '/security/mfa',
            ),
          ],
          const Divider(color: Color(0xFF69538E), height: 28),
          entry('Help & docs', Icons.help_outline_rounded, '/policies'),
          const SizedBox(height: 28),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0x334C388C),
              border: Border.all(color: const Color(0x557B67B3)),
              borderRadius: BorderRadius.circular(19),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Image.asset(
                    'assets/illustrations/reqviora-idea-bulb.webp',
                    height: 85,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Turn your idea into a complete UI/UX blueprint',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 13),
                FilledButton.icon(
                  onPressed: () => openStudioProjectDialog(context, ref),
                  icon: const Icon(Icons.add, size: 17),
                  label: const Text('Create project'),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEADFFF),
                    foregroundColor: AppColors.purple,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const _WorkspaceStatus(),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () async {
              if (isLocalDemo) {
                frontendIdentity.signOut();
              } else {
                try {
                  await ref.read(authRepositoryProvider).logout();
                } catch (_) {
                  authSession.signOut();
                }
              }
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout, color: Colors.white, size: 17),
            label: const Text('Logout', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceStatus extends StatefulWidget {
  const _WorkspaceStatus();

  @override
  State<_WorkspaceStatus> createState() => _WorkspaceStatusState();
}

class _WorkspaceStatusState extends State<_WorkspaceStatus> {
  @override
  void initState() {
    super.initState();
    authSession.addListener(_changed);
    backendConnection.addListener(_changed);
  }

  void _changed() {
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
      return;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    authSession.removeListener(_changed);
    backendConnection.removeListener(_changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text =
        isLocalDemo
            ? 'Local demo · SQLite storage'
            : switch (authSession.phase) {
              AuthSessionPhase.restoring => 'Restoring session…',
              AuthSessionPhase.expired => 'Session expired',
              AuthSessionPhase.signInRequired => 'Sign-in required',
              AuthSessionPhase.authenticated => switch (backendConnection
                  .phase) {
                BackendConnectionPhase.connecting => 'Connecting…',
                BackendConnectionPhase.reconnecting => 'Reconnecting…',
                BackendConnectionPhase.unavailable => 'Backend unavailable',
                _ => 'Authenticated session active',
              },
            };
    return Text(
      text,
      key: const ValueKey('workspace-connection-status'),
      style: const TextStyle(fontSize: 11, color: Colors.white70),
    );
  }
}
