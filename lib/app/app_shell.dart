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

part 'app_shell_header.dart';
part 'app_shell_navigation.dart';
part 'app_shell_status.dart';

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
