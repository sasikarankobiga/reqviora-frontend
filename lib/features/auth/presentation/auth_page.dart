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

  Future<void> submitForm({bool resend = false}) async {
    if (isLoading || registrationComplete || isLocalDemo) return;
    if (!isRegister && (_loginThrottle?.isActive ?? false)) return;
    if (resend && _resendSeconds > 0) return;

    _requestingNewCode = resend;
    _hasValidationErrors = !(formKey.currentState?.validate() ?? false);
    _requestingNewCode = false;
    if (_hasValidationErrors) {
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
      successMessage = null;
    });

    try {
      final repository = ref.read(authRepositoryProvider);

      if (isRegister) {
        final result = await repository.registerAccount(
          emailController.text.trim(),
          passwordController.text,
          displayNameController.text.trim(),
        );

        if (!mounted) return;

        passwordController.clear();
        confirmPasswordController.clear();
        final registrationNotice =
            result.verificationEmailSent
                ? uiText(
                  context,
                  'Account created. A verification email was requested. '
                      'Check your inbox and spam folder before signing in.',
                  'கணக்கு உருவாக்கப்பட்டது. உறுதிப்படுத்தல் மின்னஞ்சல் '
                      'கோரப்பட்டது. உள்நுழைவதற்கு முன் உங்கள் அஞ்சல் மற்றும் '
                      'தேவையற்ற அஞ்சல் கோப்புறையைச் சரிபார்க்கவும்.',
                )
                : uiText(
                  context,
                  'Account created, but the email service could not accept '
                      'the verification message. Use the resend form; do not '
                      'register again.',
                  'கணக்கு உருவாக்கப்பட்டது, ஆனால் மின்னஞ்சல் சேவையால் '
                      'உறுதிப்படுத்தல் செய்தியை ஏற்க முடியவில்லை. மீண்டும் '
                      'அனுப்பும் படிவத்தைப் பயன்படுத்தவும்; மீண்டும் பதிவு '
                      'செய்ய வேண்டாம்.',
                );
        setState(() {
          registrationComplete = true;
          successMessage = registrationNotice;
        });
      } else if (showAuthenticatorCode) {
        await repository.signIn(
          emailController.text.trim(),
          passwordController.text,
          otpCode: otpController.text.trim(),
        );

        if (!mounted) return;
        context.go(widget.postSignInPath ?? '/projects');
      } else if (emailOtpRequired && !resend) {
        final challenge = _loginChallenge;
        if (challenge == null ||
            !challenge.expiresAt.isAfter(DateTime.now().toUtc())) {
          throw const ApiException(
            401,
            'The sign-in code expired. Request a new code.',
          );
        }
        await repository.verifyLoginChallenge(
          emailController.text.trim(),
          passwordController.text,
          challenge,
          otpController.text.trim(),
        );

        if (!mounted) return;
        context.go(widget.postSignInPath ?? '/projects');
      } else {
        final challenge = await repository.startLoginChallenge(
          emailController.text.trim(),
          passwordController.text,
        );
        if (!mounted) return;
        setState(() {
          emailOtpRequired = true;
          otpController.clear();
          _setLoginChallenge(challenge);
          errorMessage = uiText(
            context,
            resend
                ? 'A new sign-in code was requested.'
                : 'Check your email for a sign-in code.',
            resend
                ? 'புதிய உள்நுழைவுக் குறியீடு கோரப்பட்டது.'
                : 'உள்நுழைவுக் குறியீட்டிற்கு உங்கள் மின்னஞ்சலைப் பார்க்கவும்.',
          );
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) otpFocus.requestFocus();
        });
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        if (!isRegister && e is ApiException && e.statusCode == 429) {
          _loginThrottle?.cancel();
          final delay = e.retryAfter ?? const Duration(seconds: 60);
          _loginThrottle = Timer(delay, () {
            if (mounted) setState(() => _loginThrottle = null);
          });
          errorMessage = uiText(
            context,
            'Too many sign-in requests. Try again when the controls are enabled.',
            'அதிகமான உள்நுழைவு கோரிக்கைகள். பொத்தான்கள் செயல்படும்போது மீண்டும் முயலவும்.',
          );
          return;
        }
        if (!isRegister &&
            e is ApiException &&
            e.message == 'admin_mfa_required') {
          showAuthenticatorCode = true;
          emailOtpRequired = false;
          _loginChallenge = null;
          otpController.clear();
          errorMessage = uiText(
            context,
            'Enter the code from your administrator authenticator app.',
            'உங்கள் நிர்வாகி அங்கீகாரச் செயலியிலுள்ள குறியீட்டை உள்ளிடவும்.',
          );
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) otpFocus.requestFocus();
          });
          return;
        }
        if (!isRegister &&
            e is ApiException &&
            e.statusCode == 401 &&
            (e.message == 'One-time password required.' ||
                e.message == 'One-time password required. (HTTP 401)' ||
                e.message == 'second_factor_required' ||
                e.message == 'second_factor_required (HTTP 401)')) {
          if (!showAuthenticatorCode) {
            final firstChallenge = !emailOtpRequired;
            emailOtpRequired = true;
            if (firstChallenge || resend) {
              otpController.clear();
              _resendTimer?.cancel();
              _resendTimer = Timer(const Duration(seconds: 60), () {
                if (mounted) setState(() => _resendTimer = null);
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) otpFocus.requestFocus();
              });
            }
            errorMessage =
                firstChallenge || resend
                    ? uiText(
                      context,
                      'Check your email for a sign-in code.',
                      'உள்நுழைவுக் குறியீட்டிற்கு உங்கள் மின்னஞ்சலைப் பார்க்கவும்.',
                    )
                    : uiText(
                      context,
                      'The code could not be verified. Check the code or request a new one.',
                      'குறியீட்டை உறுதிப்படுத்த முடியவில்லை. சரிபார்க்கவும் அல்லது புதியதைக் கோரவும்.',
                    );
            return;
          }
        }

        if (emailOtpRequired &&
            e is ApiException &&
            e.message == 'The sign-in code expired. Request a new code.') {
          _resendTimer?.cancel();
          emailOtpRequired = false;
          _loginChallenge = null;
          _resendSeconds = 0;
          otpController.clear();
          errorMessage = uiText(
            context,
            'The sign-in code expired. Sign in again to request a new code.',
            'உள்நுழைவுக் குறியீடு காலாவதியானது. புதிய குறியீட்டைக் கோர மீண்டும் உள்நுழையவும்.',
          );
        } else if (emailOtpRequired &&
            e is ApiException &&
            e.statusCode == 401) {
          final challenge = _loginChallenge;
          if (challenge != null) {
            final remaining = challenge.attemptsRemaining - 1;
            if (remaining > 0) {
              _loginChallenge = LoginChallenge(
                id: challenge.id,
                expiresAt: challenge.expiresAt,
                resendAvailableAt: challenge.resendAvailableAt,
                attemptsRemaining: remaining,
              );
            } else {
              _resendTimer?.cancel();
              emailOtpRequired = false;
              _loginChallenge = null;
              _resendSeconds = 0;
            }
          }
          otpController.clear();
          errorMessage = uiText(
            context,
            emailOtpRequired
                ? 'The code could not be verified. Check the code or request a new one.'
                : 'The code is no longer valid. Sign in again to request a new one.',
            emailOtpRequired
                ? 'குறியீட்டை உறுதிப்படுத்த முடியவில்லை. சரிபார்க்கவும் அல்லது புதியதைக் கோரவும்.'
                : 'குறியீடு இனி செல்லுபடியாகாது. புதிய குறியீட்டைக் கோர மீண்டும் உள்நுழையவும்.',
          );
        } else {
          errorMessage = authErrorMessage(e);
        }
      });
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  bool _requestingNewCode = false;

  Widget buildAuthForm(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const AuthBrandHeader(),
            const SizedBox(height: 36),
            Text(
              isRegister
                  ? uiText(
                    context,
                    'Create your account',
                    'உங்கள் கணக்கை உருவாக்குங்கள்',
                  )
                  : uiText(context, 'Welcome back', 'மீண்டும் வரவேற்கிறோம்'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Color(0xFF14182F),
                fontSize: 34,
                fontWeight: FontWeight.w900,
                letterSpacing: -.8,
              ),
            ),

            const SizedBox(height: 8),

            const SizedBox(height: 4),
            const Align(
              alignment: Alignment.centerRight,
              child: LanguageSwitcher(),
            ),

            Text(
              uiText(
                context,
                isRegister
                    ? 'Get started with REQVIORA and build your next product with a structured second brain.'
                    : 'Log in to your REQVIORA account',
                'உங்கள் REQVIORA பணியிடத்திற்கான பாதுகாப்பான அணுகல்',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted),
            ),

            if (isLocalDemo) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0EBFF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'Design preview only. Authentication requires the backend; open the demo workspace to explore safely.',
                  style: TextStyle(fontSize: 12, color: AppColors.purple),
                ),
              ),
              const SizedBox(height: 13),
              OutlinedButton.icon(
                onPressed: () => context.go('/projects'),
                icon: const Icon(Icons.dashboard_outlined),
                label: Text(
                  uiText(
                    context,
                    'Open demo workspace',
                    'மாதிரி பணியிடத்தைத் திறக்கவும்',
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            const SizedBox(height: 24),

            // Display Name is required only for registration.
            if (isRegister) ...[
              TextFormField(
                key: const ValueKey('auth-display-name'),
                controller: displayNameController,
                enabled: !isLoading && !registrationComplete,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: InputDecoration(
                  labelText: uiText(context, 'Full Name', 'பயனர் பெயர்'),
                  hintText: uiText(
                    context,
                    'Enter your full name',
                    'உங்கள் முழுப் பெயரை உள்ளிடவும்',
                  ),
                  prefixIcon: const Icon(Icons.person_outline),
                ),
                validator: (value) {
                  final name = (value ?? '').trim();

                  if (name.isEmpty) {
                    return uiText(
                      context,
                      'Display name is required',
                      'பயனர் பெயர் அவசியம்',
                    );
                  }

                  if (name.length < 2) {
                    return uiText(
                      context,
                      'Display name must contain at least 2 characters',
                      'பயனர் பெயரில் குறைந்தது 2 எழுத்துகள் இருக்க வேண்டும்',
                    );
                  }

                  if (name.length > 200) {
                    return uiText(
                      context,
                      'Display name must not exceed 200 characters',
                      'பயனர் பெயர் 200 எழுத்துகளைத் தாண்டக்கூடாது',
                    );
                  }

                  return null;
                },
              ),

              const SizedBox(height: 16),
            ],

            // Email field.
            TextFormField(
              key: const ValueKey('auth-email'),
              controller: emailController,
              enabled: !isLoading && !registrationComplete,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.email],
              onChanged: isRegister ? null : (_) => _clearLoginChallenge(),
              decoration: InputDecoration(
                labelText: uiText(
                  context,
                  'Email address',
                  'மின்னஞ்சல் முகவரி',
                ),
                hintText: uiText(
                  context,
                  'Enter your email address',
                  'உங்கள் மின்னஞ்சல் முகவரியை உள்ளிடவும்',
                ),
                prefixIcon: const Icon(Icons.mail_outline_rounded),
              ),
              validator:
                  (value) => localizedValidation(
                    context,
                    AuthValidation.validateEmail(value),
                  ),
            ),

            const SizedBox(height: 16),

            // Password field.
            TextFormField(
              key: const ValueKey('auth-password'),
              controller: passwordController,
              enabled: !isLoading && !registrationComplete,
              obscureText: !showPassword,
              textInputAction:
                  isRegister ? TextInputAction.next : TextInputAction.done,
              onFieldSubmitted: isRegister ? null : (_) => submitForm(),
              onChanged: isRegister ? null : (_) => _clearLoginChallenge(),
              autofillHints:
                  isRegister
                      ? const [AutofillHints.newPassword]
                      : const [AutofillHints.password],
              decoration: InputDecoration(
                labelText: uiText(context, 'Password', 'கடவுச்சொல்'),
                hintText:
                    isRegister
                        ? uiText(
                          context,
                          'Create a password',
                          'கடவுச்சொல்லை உருவாக்கவும்',
                        )
                        : uiText(
                          context,
                          'Enter your password',
                          'உங்கள் கடவுச்சொல்லை உள்ளிடவும்',
                        ),
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip:
                      showPassword
                          ? uiText(
                            context,
                            'Hide password',
                            'கடவுச்சொல்லை மறைக்கவும்',
                          )
                          : uiText(
                            context,
                            'Show password',
                            'கடவுச்சொல்லைக் காட்டவும்',
                          ),
                  onPressed:
                      isLoading
                          ? null
                          : () {
                            setState(() {
                              showPassword = !showPassword;
                            });
                          },
                  icon: Icon(
                    showPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator:
                  (value) => localizedValidation(
                    context,
                    AuthValidation.validatePassword(value),
                  ),
            ),

            // Confirm password is visible only in registration.
            if (isRegister) ...[
              const SizedBox(height: 16),

              TextFormField(
                key: const ValueKey('auth-confirm-password'),
                controller: confirmPasswordController,
                enabled: !isLoading && !registrationComplete,
                obscureText: !showConfirmPassword,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => submitForm(),
                decoration: InputDecoration(
                  labelText: uiText(
                    context,
                    'Confirm Password',
                    'கடவுச்சொல்லை உறுதிப்படுத்தவும்',
                  ),
                  hintText: uiText(
                    context,
                    'Confirm your password',
                    'உங்கள் கடவுச்சொல்லை உறுதிப்படுத்தவும்',
                  ),
                  prefixIcon: const Icon(Icons.lock_reset_outlined),
                  suffixIcon: IconButton(
                    tooltip:
                        showConfirmPassword
                            ? uiText(
                              context,
                              'Hide confirm password',
                              'உறுதிப்படுத்தும் கடவுச்சொல்லை மறைக்கவும்',
                            )
                            : uiText(
                              context,
                              'Show confirm password',
                              'உறுதிப்படுத்தும் கடவுச்சொல்லைக் காட்டவும்',
                            ),
                    onPressed:
                        isLoading
                            ? null
                            : () {
                              setState(() {
                                showConfirmPassword = !showConfirmPassword;
                              });
                            },
                    icon: Icon(
                      showConfirmPassword
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                    ),
                  ),
                ),
                validator: (value) {
                  return localizedValidation(
                    context,
                    AuthValidation.validateConfirmPassword(
                      value,
                      passwordController.text,
                    ),
                  );
                },
              ),

              const SizedBox(height: 10),

              Text(
                uiText(
                  context,
                  'Use at least 12 characters for your password.',
                  'கடவுச்சொல்லில் குறைந்தது 12 எழுத்துகளைப் பயன்படுத்தவும்.',
                ),
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
            ],

            // Optional authenticator code toggle.
            if (!isRegister && !emailOtpRequired) ...[
              const SizedBox(height: 8),

              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('auth-toggle-mfa'),
                  onPressed:
                      isLoading
                          ? null
                          : () {
                            setState(() {
                              showAuthenticatorCode = !showAuthenticatorCode;

                              if (!showAuthenticatorCode) {
                                otpController.clear();
                              }
                            });
                          },
                  icon: const Icon(Icons.security_outlined),
                  label: Text(
                    showAuthenticatorCode
                        ? uiText(
                          context,
                          'Hide authenticator code',
                          'அங்கீகாரக் குறியீட்டை மறைக்கவும்',
                        )
                        : uiText(
                          context,
                          'Use an authenticator code',
                          'அங்கீகாரக் குறியீட்டைப் பயன்படுத்தவும்',
                        ),
                  ),
                ),
              ),
            ],

            // OTP is displayed only when requested.
            if (!isRegister && (showAuthenticatorCode || emailOtpRequired)) ...[
              const SizedBox(height: 12),

              TextFormField(
                key: const ValueKey('auth-otp'),
                controller: otpController,
                focusNode: otpFocus,
                enabled: !isLoading && !registrationComplete,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) => submitForm(),
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                decoration: InputDecoration(
                  labelText: uiText(
                    context,
                    emailOtpRequired ? 'Email code' : 'Authenticator code',
                    emailOtpRequired
                        ? 'மின்னஞ்சல் குறியீடு'
                        : 'அங்கீகாரக் குறியீடு',
                  ),
                  helperText: uiText(
                    context,
                    emailOtpRequired
                        ? 'Enter the six-digit sign-in code.'
                        : 'Enter the code from your authenticator app.',
                    emailOtpRequired
                        ? 'ஆறு இலக்க உள்நுழைவுக் குறியீட்டை உள்ளிடவும்.'
                        : 'அங்கீகார செயலியிலுள்ள குறியீட்டை உள்ளிடவும்.',
                  ),
                  helperMaxLines: 2,
                  prefixIcon: const Icon(Icons.security_outlined),
                ),
                validator: (value) {
                  if (_requestingNewCode) return null;
                  final code = (value ?? '').trim();

                  return RegExp(r'^\d{6}$').hasMatch(code)
                      ? null
                      : uiText(
                        context,
                        'Enter a valid 6-digit code',
                        'சரியான 6 இலக்கக் குறியீட்டை உள்ளிடவும்',
                      );
                },
              ),
              if (emailOtpRequired)
                TextButton(
                  onPressed:
                      isLoading || _resendSeconds > 0 || _loginThrottle != null
                          ? null
                          : () => submitForm(resend: true),
                  child: Text(
                    uiText(
                      context,
                      _resendSeconds > 0
                          ? 'Request a new code in ${_resendSeconds}s'
                          : 'Request a new code',
                      _resendSeconds > 0
                          ? '$_resendSeconds வினாடிகளில் புதிய குறியீட்டைக் கோரவும்'
                          : 'புதிய குறியீட்டைக் கோரவும்',
                    ),
                  ),
                ),
            ],

            const SizedBox(height: 24),

            // Submit button.
            AuthGradientButton(
              buttonKey: const ValueKey('auth-submit'),
              onPressed:
                  isLocalDemo ||
                          isLoading ||
                          registrationComplete ||
                          _loginThrottle != null
                      ? null
                      : submitForm,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child:
                    isLoading
                        ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : Text(
                          isRegister
                              ? uiText(
                                context,
                                'Create Account',
                                'கணக்கை உருவாக்கு',
                              )
                              : uiText(context, 'Sign In', 'உள்நுழைக'),
                        ),
              ),
            ),

            const SizedBox(height: 14),

            if (!isRegister) ...[
              const SizedBox(height: 12),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 14),
                    child: Text(
                      'Or continue with',
                      style: TextStyle(color: AppColors.muted),
                    ),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 12),
              Tooltip(
                message: 'Google sign-in is not configured on this backend.',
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
                onPressed:
                    isLoading ? null : () => context.go('/forgot-password'),
                child: Text(
                  uiText(
                    context,
                    'Forgot password?',
                    'கடவுச்சொல் மறந்துவிட்டதா?',
                  ),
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
                child: InlineError(localizedAuthError(context, errorMessage!)),
              ),

              if (isRegister && !registrationComplete) ...[
                const SizedBox(height: 8),

                const Text(
                  'If account creation was interrupted, check your email '
                  'before submitting again.',
                  style: TextStyle(fontSize: 12, color: AppColors.muted),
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
                    successMessage!,
                    style: const TextStyle(color: Color(0xFF23663A)),
                  ),
                ),
              ),

              if (registrationComplete) ...[
                const SizedBox(height: 8),
                TextButton(
                  key: const ValueKey('registration-resend-link'),
                  onPressed:
                      isLoading ? null : () => context.go('/verify-email'),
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
                    uiText(
                      context,
                      'Continue to sign in',
                      'உள்நுழைவுக்குத் தொடரவும்',
                    ),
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
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: AuthVisualShell(
      kind: isRegister ? AuthVisualKind.register : AuthVisualKind.login,
      content: buildAuthForm(context),
    ),
  );
}
