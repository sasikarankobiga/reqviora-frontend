import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';

import '../../../l10n/language_settings.dart';

/// Shared brand frame for account forms. The artwork is cropped from the
/// design references supplied for this project; forms remain real Flutter UI.
enum AuthVisualKind { login, register, forgot, verify }

class AuthVisualShell extends StatelessWidget {
  const AuthVisualShell({super.key, required this.kind, required this.content});
  final AuthVisualKind kind;
  final Widget content;

  String get illustration => switch (kind) {
    AuthVisualKind.login => 'assets/illustrations/auth-login-panel.webp',
    AuthVisualKind.register => 'assets/illustrations/auth-register-panel.webp',
    AuthVisualKind.forgot => 'assets/illustrations/auth-forgot-panel.webp',
    AuthVisualKind.verify => 'assets/illustrations/auth-verify-panel.webp',
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= 930;
      return Container(
        color: const Color(0xFFF9F8FF),
        child: Row(
          children: [
            if (wide)
              Expanded(
                flex: 49,
                child: SizedBox.expand(
                  child: Semantics(
                    label: uiText(
                      context,
                      'REQVIORA Second Brain — product design branding',
                      'REQVIORA தயாரிப்பு வடிவமைப்பு அடையாளம்',
                    ),
                    image: true,
                    child: Image.asset(
                      illustration,
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                    ),
                  ),
                ),
              ),
            Expanded(
              flex: 51,
              child: Container(
                decoration: const BoxDecoration(color: Color(0xFFFAF9FF)),
                child: SafeArea(
                  child: SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight:
                            constraints.maxHeight > 80
                                ? constraints.maxHeight - 50
                                : 0,
                      ),
                      child: Center(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: constraints.maxWidth < 480 ? 22 : 36,
                            vertical: 34,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 520),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                content,
                                if (kind == AuthVisualKind.login &&
                                    !isLocalDemo)
                                  TextButton(
                                    key: const ValueKey(
                                      'admin-mfa-enrollment-link',
                                    ),
                                    onPressed: () => context.go('/admin-mfa'),
                                    child: Text(
                                      uiText(
                                        context,
                                        'Set up administrator MFA',
                                        'நிர்வாகி பலகாரணி அங்கீகாரத்தை அமைக்கவும்',
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({super.key, this.subtitle = 'SECOND BRAIN PROJECT'});
  final String subtitle;

  @override
  Widget build(BuildContext context) => Center(
    child: Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Image.asset('assets/logos/reqviora-v8-mark.png', width: 56, height: 56),
        const SizedBox(width: 12),
        Container(width: 1, height: 43, color: const Color(0xFFCECADE)),
        const SizedBox(width: 13),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'REQVIORA',
              style: TextStyle(
                fontSize: 28,
                letterSpacing: 2,
                color: Color(0xFF151832),
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle == 'SECOND BRAIN PROJECT'
                  ? uiText(context, subtitle, 'SECOND BRAIN திட்டம்')
                  : subtitle,
              style: const TextStyle(
                fontSize: 10,
                letterSpacing: 2.2,
                fontWeight: FontWeight.w700,
                color: Color(0xFF858197),
              ),
            ),
          ],
        ),
      ],
    ),
  );
}

class AuthGradientButton extends StatelessWidget {
  const AuthGradientButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.buttonKey,
  });
  final VoidCallback? onPressed;
  final Widget child;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 56),
    decoration: BoxDecoration(
      gradient:
          onPressed == null
              ? null
              : const LinearGradient(
                colors: [Color(0xFF883EF0), Color(0xFF4F24C4)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
      color: onPressed == null ? const Color(0xFFE7E2F1) : null,
      borderRadius: BorderRadius.circular(13),
      boxShadow:
          onPressed == null
              ? null
              : const [
                BoxShadow(
                  color: Color(0x264D24B8),
                  blurRadius: 15,
                  offset: Offset(0, 7),
                ),
              ],
    ),
    child: FilledButton(
      key: buttonKey,
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: Colors.transparent,
        disabledBackgroundColor: Colors.transparent,
        shadowColor: Colors.transparent,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      child: child,
    ),
  );
}
