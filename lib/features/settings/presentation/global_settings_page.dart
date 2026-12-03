import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_shell.dart';
import '../../../app/theme.dart';
import '../../../app/widgets.dart';
import '../../../core/config/app_config.dart';
import '../../../l10n/language_settings.dart';

/// Workspace-level preferences. Project-specific theme remains inside Builder.
class GlobalSettingsPage extends StatelessWidget {
  const GlobalSettingsPage({super.key});

  @override
  Widget build(BuildContext context) => AppShell(
    pageTitle: 'Settings',
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Workspace settings', style: TextStyle(fontSize: 27,
        fontWeight: FontWeight.w900, color: AppColors.ink)),
      const SizedBox(height: 7),
      const Text('Manage your workspace preferences, account and privacy.',
        style: TextStyle(color: AppColors.muted)),
      const SizedBox(height: 20),
      SurfaceCard(child: Column(children: [
        const ListTile(leading: Icon(Icons.language_outlined,
          color: AppColors.purple), title: Text('Language'),
          subtitle: Text('Change the REQVIORA interface language'),
          trailing: LanguageSwitcher()),
        const Divider(color: AppColors.line),
        ListTile(leading: const Icon(Icons.person_outline,
          color: AppColors.purple), title: const Text('My profile'),
          subtitle: const Text('Account details, picture and personal information'),
          enabled: !isLocalDemo,
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.go('/account')),
        const Divider(color: AppColors.line),
        ListTile(leading: const Icon(Icons.shield_outlined,
          color: AppColors.purple), title: const Text('Security'),
          subtitle: const Text('Authenticator setup and account protection'),
          enabled: !isLocalDemo,
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: isLocalDemo ? null : () => context.go('/security/mfa')),
      ])),
      const SizedBox(height: 20),
      SurfaceCard(child: Column(children: [
        ListTile(leading: const Icon(Icons.layers_outlined,
          color: AppColors.purple), title: const Text('Design preferences'),
          subtitle: const Text('Open any project to adjust themes, typography and canvas preferences'),
          onTap: () => context.go('/projects'),
          trailing: const Icon(Icons.chevron_right_rounded)),
        const Divider(color: AppColors.line),
        ListTile(leading: const Icon(Icons.policy_outlined,
          color: AppColors.purple), title: const Text('Privacy & policies'),
          subtitle: const Text('Read workspace policy and terms'),
          onTap: () => context.go('/policies'),
          trailing: const Icon(Icons.chevron_right_rounded)),
        const Divider(color: AppColors.line),
        const ListTile(leading: Icon(Icons.credit_card_outlined,
          color: AppColors.purple), title: Text('Subscription & billing'),
          subtitle: Text('Plans and billing are shown per project when configured.'),
          trailing: Text('Backend required',
            style: TextStyle(color: AppColors.muted, fontSize: 11))),
      ])),
      const SizedBox(height: 18),
      if (isLocalDemo) const Text(
        'Frontend-only mode: authentication, payments and account changes are unavailable. No live customer data is shown.',
        style: TextStyle(color: AppColors.muted, fontSize: 12)),
    ]),
  );
}
