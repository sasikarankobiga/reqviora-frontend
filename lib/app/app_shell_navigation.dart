part of 'app_shell.dart';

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
          entry(
            uiText(
              context,
              uiText(context, 'Templates', 'வார்ப்புருக்கள்'),
              'வார்ப்புருக்கள்',
            ),
            Icons.layers_outlined,
            '/projects',
          ),
          if (projectId != null) ...[
            entry(
              uiText(
                context,
                uiText(context, 'Current project', 'தற்போதைய திட்டம்'),
                'தற்போதைய திட்டம்',
              ),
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
            uiText(
              context,
              uiText(context, 'Settings', 'அமைப்புகள்'),
              'அமைப்புகள்',
            ),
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
              uiText(
                context,
                uiText(
                  context,
                  'Authenticator MFA setup',
                  'பல காரணி அங்கீகார அமைப்பு',
                ),
                'பல காரணி அங்கீகார அமைப்பு',
              ),
              Icons.shield_outlined,
              '/security/mfa',
            ),
          ],
          const Divider(color: Color(0xFF69538E), height: 28),
          entry(
            uiText(
              context,
              uiText(context, 'Help & docs', 'உதவி மற்றும் ஆவணங்கள்'),
              'உதவி மற்றும் ஆவணங்கள்',
            ),
            Icons.help_outline_rounded,
            '/policies',
          ),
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
                Text(
                  uiText(
                    context,
                    uiText(
                      context,
                      'Turn your idea into a complete UI/UX blueprint',
                      'உங்கள் யோசனையை முழுமையான UI/UX வடிவமைப்பாக மாற்றுங்கள்',
                    ),
                    'உங்கள் யோசனையை முழுமையான UI/UX வடிவமைப்பாக மாற்றுங்கள்',
                  ),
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
                  label: Text(
                    uiText(
                      context,
                      uiText(context, 'Create project', 'திட்டத்தை உருவாக்கு'),
                      'திட்டத்தை உருவாக்கு',
                    ),
                  ),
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
            label: Text(
              uiText(
                context,
                uiText(context, 'Logout', 'வெளியேறு'),
                'வெளியேறு',
              ),
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}
