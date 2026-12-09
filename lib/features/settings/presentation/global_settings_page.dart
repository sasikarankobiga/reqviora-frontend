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
    pageTitle: uiText(context, 'Settings', 'அமைப்புகள்'),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(uiText(context, 'Workspace settings', 'பணியிட அமைப்புகள்'), style: const TextStyle(fontSize: 27,
        fontWeight: FontWeight.w900, color: AppColors.ink)),
      const SizedBox(height: 7),
      Text(uiText(context, 'Manage your workspace preferences, account and privacy.', 'பணியிட விருப்பங்கள், கணக்கு மற்றும் தனியுரிமையை நிர்வகிக்கவும்.'), style: const TextStyle(color: AppColors.muted)),
      const SizedBox(height: 20),
      SurfaceCard(child: Column(children: [
        const ListTile(leading: Icon(Icons.language_outlined,
          color: AppColors.purple), title: LocalizedUiText('Language'),
          subtitle: LocalizedUiText('Change the REQVIORA interface language'),
          trailing: LanguageSwitcher()),
        const Divider(color: AppColors.line),
        ListTile(leading: const Icon(Icons.person_outline,
          color: AppColors.purple), title: const LocalizedUiText('My profile'),
          subtitle: const LocalizedUiText('Account details, picture and personal information'),
          enabled: !isLocalDemo,
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: () => context.go('/account')),
        const Divider(color: AppColors.line),
        ListTile(leading: const Icon(Icons.shield_outlined,
          color: AppColors.purple), title: const LocalizedUiText('Security'),
          subtitle: const LocalizedUiText('Authenticator setup and account protection'),
          enabled: !isLocalDemo,
          trailing: const Icon(Icons.chevron_right_rounded),
          onTap: isLocalDemo ? null : () => context.go('/security/mfa')),
      ])),
      const SizedBox(height: 20),
      SurfaceCard(child: Column(children: [
        ListTile(leading: const Icon(Icons.layers_outlined,
          color: AppColors.purple), title: const LocalizedUiText('Design preferences'),
          subtitle: const LocalizedUiText('Open any project to adjust themes, typography and canvas preferences'),
          onTap: () => context.go('/projects'),
          trailing: const Icon(Icons.chevron_right_rounded)),
        const Divider(color: AppColors.line),
        ListTile(leading: const Icon(Icons.policy_outlined,
          color: AppColors.purple), title: const LocalizedUiText('Privacy & policies'),
          subtitle: const LocalizedUiText('Read workspace policy and terms'),
          onTap: () => context.go('/policies'),
          trailing: const Icon(Icons.chevron_right_rounded)),
        const Divider(color: AppColors.line),
        ListTile(leading: const Icon(Icons.credit_card_outlined,
          color: AppColors.purple), title: const LocalizedUiText('Subscription & billing'),
          subtitle: const LocalizedUiText('Plans and billing are shown per project when configured.'),
          trailing: Text(uiText(context, 'Backend required', 'பின்தளம் தேவை'),
            style: const TextStyle(color: AppColors.muted, fontSize: 11))),
      ])),
      const SizedBox(height: 18),
      if (isLocalDemo) Text(
        uiText(context, 'Frontend-only mode: authentication, payments and account changes are unavailable. No live customer data is shown.', 'முன்தள மாதிரி முறை: அங்கீகாரம், கட்டணம் மற்றும் கணக்கு மாற்றங்கள் கிடைக்காது. உண்மையான வாடிக்கையாளர் தரவு காட்டப்படாது.'),
        style: const TextStyle(color: AppColors.muted, fontSize: 12)),
    ]),
  );
}
