import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../app/widgets.dart';
import '../../../core/network/api_client.dart';
import '../../../core/config/app_config.dart';
import '../application/auth_providers.dart';
import '../domain/auth_validation.dart';
import '../domain/auth_error_message.dart';
import '../domain/login_challenge.dart';
import '../../privacy/presentation/policy_pages.dart';
import '../../../l10n/language_settings.dart';
import 'auth_visual_shell.dart';
import 'auth_localized_errors.dart';
import 'auth_localized_notices.dart';

part 'auth_page_submission.dart';
part 'auth_page_form.dart';
part 'auth_page_credentials.dart';
part 'auth_page_verification.dart';
part 'auth_page_feedback.dart';

class AuthPage extends ConsumerStatefulWidget {
  const AuthPage({
    super.key,
    this.register = false,
    this.showRegistrationSuccess = false,
    this.postSignInPath,
  });

  final bool register;
  final bool showRegistrationSuccess;
  final String? postSignInPath;

  @override
  ConsumerState<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends ConsumerState<AuthPage> {
  final formKey = GlobalKey<FormState>();

  final displayNameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmPasswordController = TextEditingController();
  final otpController = TextEditingController();
  final otpFocus = FocusNode();
  Timer? _resendTimer;
  Timer? _loginThrottle;
  LoginChallenge? _loginChallenge;
  int _resendSeconds = 0;

  late bool isRegister;

  bool isLoading = false;
  bool showPassword = false;
  bool showConfirmPassword = false;
  bool showAuthenticatorCode = false;
  bool useRecoveryCode = false;
  bool emailOtpRequired = false;

  String? errorMessage;
  String? successMessage;
  bool registrationComplete = false;
  Locale? _formLocale;
  bool _hasValidationErrors = false;

  @override
  void initState() {
    super.initState();

    isRegister = widget.register;

    if (widget.showRegistrationSuccess) {
      successMessage =
          'Registration completed. Check your email for a '
          'verification link before signing in.';
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final locale = Localizations.localeOf(context);
    final previousLocale = _formLocale;
    _formLocale = locale;
    if (previousLocale == null ||
        previousLocale == locale ||
        !_hasValidationErrors) {
      return;
    }

    // Wait for the form to rebuild with validators in the new locale.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _hasValidationErrors) {
        _hasValidationErrors = !(formKey.currentState?.validate() ?? true);
      }
    });
  }

  @override
  void dispose() {
    displayNameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
    otpController.dispose();
    otpFocus.dispose();
    _resendTimer?.cancel();
    _loginThrottle?.cancel();

    super.dispose();
  }

  void switchMode() {
    if (isLoading) return;

    context.go(isRegister ? '/login' : '/register');
  }

  void _setLoginChallenge(LoginChallenge challenge) {
    _resendTimer?.cancel();
    _loginChallenge = challenge;
    void updateCountdown() {
      final remaining = challenge.resendAvailableAt.difference(
        DateTime.now().toUtc(),
      );
      _resendSeconds = remaining.isNegative ? 0 : remaining.inSeconds + 1;
    }

    updateCountdown();
    if (_resendSeconds == 0) return;
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return timer.cancel();
      setState(() {
        updateCountdown();
        if (_resendSeconds == 0) timer.cancel();
      });
    });
  }

  void _clearLoginChallenge() {
    if (!emailOtpRequired && _loginChallenge == null) return;
    _resendTimer?.cancel();
    setState(() {
      emailOtpRequired = false;
      _loginChallenge = null;
      _resendSeconds = 0;
      otpController.clear();
      errorMessage = null;
    });
  }

  void _updateAuthState(VoidCallback action) => setState(action);

  Future<void> submitForm({bool resend = false}) =>
      _submitAuthForm(resend: resend);

  bool _requestingNewCode = false;

  Widget buildAuthForm(BuildContext context) => _buildAuthForm(context);

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AuthVisualShell(
      kind: isRegister ? AuthVisualKind.register : AuthVisualKind.login,
      content: buildAuthForm(context),
    ),
  );
}
