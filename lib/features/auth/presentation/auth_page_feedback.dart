part of 'auth_page.dart';

extension _AuthPageFeedback on _AuthPageState {
  List<Widget> _buildFeedbackFields(BuildContext context) => [
    if (!isRegister) ...[
      const SizedBox(height: 12),
      Row(
        children: [
          const Expanded(child: Divider()),
          Flexible(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                localizedAuthNotice(context, 'Or continue with'),
                textAlign: TextAlign.center,
                softWrap: true,
                style: const TextStyle(color: AppColors.muted),
              ),
            ),
          ),
          const Expanded(child: Divider()),
        ],
      ),
      const SizedBox(height: 12),
      Tooltip(
        message: localizedAuthNotice(
          context,
          'Google sign-in is not configured on this backend.',
        ),
        child: OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
          label: Text(
            uiText(
              context,
              'Continue with Google · Unavailable',
              'Google மூலம் தொடரவும் · கிடைக்கவில்லை',
            ),
          ),
        ),
      ),
    ],

    // Switch Login / Registration mode.
    TextButton(
      key: const ValueKey('auth-switch-mode'),
      onPressed: isLoading ? null : switchMode,
      child: Text(
        isRegister
            ? uiText(
              context,
              'Already have an account? Sign in',
              'ஏற்கனவே கணக்கு உள்ளதா? உள்நுழைக',
            )
            : uiText(
              context,
              'New to REQVIORA? Create account',
              'புதிய பயனரா? பதிவு செய்யுங்கள்',
            ),
      ),
    ),

    if (!isRegister) ...[
      TextButton(
        onPressed: isLoading ? null : () => context.go('/forgot-password'),
        child: Text(
          uiText(context, 'Forgot password?', 'கடவுச்சொல் மறந்துவிட்டதா?'),
        ),
      ),

      TextButton(
        onPressed: isLoading ? null : () => context.go('/verify-email'),
        child: Text(
          uiText(
            context,
            'Request email verification',
            'மின்னஞ்சல் உறுதிப்படுத்தல் கோருக',
          ),
        ),
      ),
    ],

    // API / validation errors.
    if (errorMessage != null) ...[
      const SizedBox(height: 12),

      Semantics(
        liveRegion: true,
        child: InlineError(
          localizedAuthNotice(
            context,
            localizedAuthError(context, errorMessage!),
          ),
        ),
      ),

      if (isRegister && !registrationComplete) ...[
        const SizedBox(height: 8),

        Text(
          localizedAuthNotice(
            context,
            'If account creation was interrupted, check your email '
            'before submitting again.',
          ),
          style: const TextStyle(fontSize: 12, color: AppColors.muted),
        ),
      ],
    ],

    // Success message after registration.
    if (successMessage != null) ...[
      const SizedBox(height: 12),

      Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFE8F5E9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            localizedAuthNotice(context, successMessage!),
            style: const TextStyle(color: Color(0xFF23663A)),
          ),
        ),
      ),

      if (registrationComplete) ...[
        const SizedBox(height: 8),
        TextButton(
          key: const ValueKey('registration-resend-link'),
          onPressed: isLoading ? null : () => context.go('/verify-email'),
          child: Text(
            uiText(
              context,
              'Resend verification email',
              'உறுதிப்படுத்தல் மின்னஞ்சலை மீண்டும் அனுப்புக',
            ),
          ),
        ),
        TextButton(
          key: const ValueKey('registration-login-link'),
          onPressed: isLoading ? null : () => context.go('/login'),
          child: Text(
            uiText(context, 'Continue to sign in', 'உள்நுழைவுக்குத் தொடரவும்'),
          ),
        ),
      ],
    ],

    const SizedBox(height: 18),

    Text(
      uiText(
        context,
        'Authentication uses the ASP.NET Core backend. '
            'Email verification and password recovery '
            'depend on backend support.',
        'உள்நுழைவு ASP.NET Core பின்தளத்தைப் பயன்படுத்துகிறது. '
            'மின்னஞ்சல் உறுதிப்படுத்தல் மற்றும் கடவுச்சொல் மீட்டமைப்பு '
            'பின்தள சேவையைச் சார்ந்தவை.',
      ),
      textAlign: TextAlign.center,
      style: const TextStyle(fontSize: 11, color: AppColors.muted),
    ),
    const Center(child: PolicyCenterLink()),
  ];
}
