part of 'app_shell.dart';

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
            title == 'Workspace / Dashboard'
                ? uiText(
                  context,
                  uiText(context, 'Dashboard', 'முகப்புப் பலகை'),
                  'முகப்புப் பலகை',
                )
                : title,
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
                hintText: uiText(
                  context,
                  uiText(
                    context,
                    'Search projects, templates, or docs...',
                    'திட்டங்கள், வார்ப்புருக்கள் அல்லது ஆவணங்களைத் தேடவும்...',
                  ),
                  'திட்டங்கள், வார்ப்புருக்கள் அல்லது ஆவணங்களைத் தேடவும்...',
                ),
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
            tooltip: uiText(
              context,
              uiText(
                context,
                'Administration (authorized accounts only)',
                'நிர்வாகம் (அங்கீகரிக்கப்பட்ட கணக்குகளுக்கு மட்டும்)',
              ),
              'நிர்வாகம் (அங்கீகரிக்கப்பட்ட கணக்குகளுக்கு மட்டும்)',
            ),
            onPressed: () => context.go('/admin'),
            icon: const Icon(Icons.admin_panel_settings_outlined),
          ),
        if (width > 460)
          IconButton(
            tooltip: uiText(
              context,
              uiText(context, 'Notifications', 'அறிவிப்புகள்'),
              'அறிவிப்புகள்',
            ),
            icon: const Icon(Icons.notifications_none_rounded),
            onPressed:
                () => showDialog<void>(
                  context: context,
                  builder:
                      (ctx) => AlertDialog(
                        title: Text(
                          uiText(
                            context,
                            uiText(context, 'Notifications', 'அறிவிப்புகள்'),
                            'அறிவிப்புகள்',
                          ),
                        ),
                        content: Text(
                          uiText(
                            context,
                            uiText(
                              context,
                              'Notifications will appear here when enabled. No unread notifications are reported.',
                              'அறிவிப்புகள் இயக்கப்பட்டதும் இங்கே காட்டப்படும். படிக்காத அறிவிப்புகள் இல்லை.',
                            ),
                            'அறிவிப்புகள் இயக்கப்பட்டதும் இங்கே காட்டப்படும். படிக்காத அறிவிப்புகள் இல்லை.',
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: Text(
                              uiText(
                                context,
                                uiText(context, 'Close', 'மூடு'),
                                'மூடு',
                              ),
                            ),
                          ),
                        ],
                      ),
                ),
          ),
        if (width > 460)
          IconButton(
            tooltip: uiText(
              context,
              uiText(context, 'Help & docs', 'உதவி மற்றும் ஆவணங்கள்'),
              'உதவி மற்றும் ஆவணங்கள்',
            ),
            icon: const Icon(Icons.help_outline_rounded),
            onPressed: () => context.go('/policies'),
          ),
        if (width > 460)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 10),
            child: SizedBox(height: 30, child: VerticalDivider()),
          ),
        PopupMenuButton<String>(
          tooltip: uiText(
            context,
            uiText(context, 'User menu', 'பயனர் பட்டியல்'),
            'பயனர் பட்டியல்',
          ),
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
                PopupMenuItem(
                  value: 'projects',
                  child: Text(
                    uiText(
                      context,
                      uiText(context, 'My projects', 'எனது திட்டங்கள்'),
                      'எனது திட்டங்கள்',
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'account',
                  child: Text(
                    uiText(
                      context,
                      uiText(context, 'My account', 'எனது கணக்கு'),
                      'எனது கணக்கு',
                    ),
                  ),
                ),
                PopupMenuItem(
                  value: 'logout',
                  child: Text(
                    uiText(
                      context,
                      uiText(context, 'Logout', 'வெளியேறு'),
                      'வெளியேறு',
                    ),
                  ),
                ),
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
                      isLocalDemo
                          ? uiText(
                            context,
                            uiText(
                              context,
                              'Product designer',
                              'தயாரிப்பு வடிவமைப்பாளர்',
                            ),
                            'தயாரிப்பு வடிவமைப்பாளர்',
                          )
                          : uiText(
                            context,
                            uiText(
                              context,
                              'Product designer',
                              'தயாரிப்பு வடிவமைப்பாளர்',
                            ),
                            'தயாரிப்பு வடிவமைப்பாளர்',
                          ),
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
