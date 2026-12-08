part of 'app_shell.dart';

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
            ? uiText(
              context,
              uiText(
                context,
                'Local demo · SQLite storage',
                'உள்ளூர் மாதிரி · SQLite சேமிப்பு',
              ),
              'உள்ளூர் மாதிரி · SQLite சேமிப்பு',
            )
            : switch (authSession.phase) {
              AuthSessionPhase.restoring => uiText(
                context,
                uiText(
                  context,
                  'Restoring session…',
                  'அமர்வு மீட்டமைக்கப்படுகிறது…',
                ),
                'அமர்வு மீட்டமைக்கப்படுகிறது…',
              ),
              AuthSessionPhase.expired => uiText(
                context,
                uiText(context, 'Session expired', 'அமர்வு காலாவதியானது'),
                'அமர்வு காலாவதியானது',
              ),
              AuthSessionPhase.signInRequired => uiText(
                context,
                uiText(context, 'Sign-in required', 'உள்நுழைவு தேவை'),
                'உள்நுழைவு தேவை',
              ),
              AuthSessionPhase.authenticated => switch (backendConnection
                  .phase) {
                BackendConnectionPhase.connecting => uiText(
                  context,
                  uiText(context, 'Connecting…', 'இணைக்கப்படுகிறது…'),
                  'இணைக்கப்படுகிறது…',
                ),
                BackendConnectionPhase.reconnecting => uiText(
                  context,
                  uiText(
                    context,
                    'Reconnecting…',
                    'மீண்டும் இணைக்கப்படுகிறது…',
                  ),
                  'மீண்டும் இணைக்கப்படுகிறது…',
                ),
                BackendConnectionPhase.unavailable => uiText(
                  context,
                  uiText(
                    context,
                    'Backend unavailable',
                    'பின்தள சேவை கிடைக்கவில்லை',
                  ),
                  'பின்தள சேவை கிடைக்கவில்லை',
                ),
                _ => uiText(
                  context,
                  uiText(
                    context,
                    'Authenticated session active',
                    'அங்கீகரிக்கப்பட்ட அமர்வு செயலில் உள்ளது',
                  ),
                  'அங்கீகரிக்கப்பட்ட அமர்வு செயலில் உள்ளது',
                ),
              },
            };
    return Text(
      text,
      key: const ValueKey('workspace-connection-status'),
      style: const TextStyle(fontSize: 11, color: Colors.white70),
    );
  }
}
