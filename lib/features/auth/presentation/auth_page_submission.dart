part of 'auth_page.dart';

extension _AuthPageSubmission on _AuthPageState {
  Future<void> _submitAuthForm({bool resend = false}) async {
    if (isLoading || registrationComplete || isLocalDemo) return;
    if (!isRegister && (_loginThrottle?.isActive ?? false)) return;
    if (resend && _resendSeconds > 0) return;

    _requestingNewCode = resend;
    _hasValidationErrors = !(formKey.currentState?.validate() ?? false);
    _requestingNewCode = false;
    if (_hasValidationErrors) {
      return;
    }

    _updateAuthState(() {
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

        TextInput.finishAutofillContext();
        passwordController.clear();
        confirmPasswordController.clear();
        final registrationNotice =
            result.verificationEmailSent
                ? 'Account created. A verification email was requested. '
                    'Check your inbox and spam folder before signing in.'
                : 'Account created, but the email service could not accept '
                    'the verification message. Use the resend form; do not '
                    'register again.';
        _updateAuthState(() {
          registrationComplete = true;
          successMessage = registrationNotice;
        });
      } else if (showAuthenticatorCode) {
        await repository.signIn(
          emailController.text.trim(),
          passwordController.text,
          otpCode: otpController.text.trim().toLowerCase(),
        );

        if (!mounted) return;
        TextInput.finishAutofillContext();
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
        TextInput.finishAutofillContext();
        context.go(widget.postSignInPath ?? '/projects');
      } else {
        final challenge = await repository.startLoginChallenge(
          emailController.text.trim(),
          passwordController.text,
        );
        if (!mounted) return;
        _updateAuthState(() {
          emailOtpRequired = true;
          otpController.clear();
          _setLoginChallenge(challenge);
          errorMessage =
              resend
                  ? 'A new sign-in code was requested.'
                  : 'Check your email for a sign-in code.';
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) otpFocus.requestFocus();
        });
      }
    } catch (e) {
      if (!mounted) return;

      _updateAuthState(() {
        if (!isRegister && e is ApiException && e.statusCode == 429) {
          _loginThrottle?.cancel();
          final delay = e.retryAfter ?? const Duration(seconds: 60);
          _loginThrottle = Timer(delay, () {
            if (mounted) _updateAuthState(() => _loginThrottle = null);
          });
          errorMessage =
              'Too many sign-in requests. Try again when the controls are enabled.';
          return;
        }
        if (!isRegister &&
            e is ApiException &&
            e.message == 'admin_mfa_required') {
          showAuthenticatorCode = true;
          emailOtpRequired = false;
          _loginChallenge = null;
          otpController.clear();
          errorMessage =
              'Enter the code from your administrator authenticator app.';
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
                if (mounted) _updateAuthState(() => _resendTimer = null);
              });
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) otpFocus.requestFocus();
              });
            }
            errorMessage =
                firstChallenge || resend
                    ? 'Check your email for a sign-in code.'
                    : 'The code could not be verified. Check the code or request a new one.';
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
          errorMessage =
              'The sign-in code expired. Sign in again to request a new code.';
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
          errorMessage =
              emailOtpRequired
                  ? 'The code could not be verified. Check the code or request a new one.'
                  : 'The code is no longer valid. Sign in again to request a new one.';
        } else {
          errorMessage = authErrorMessage(e);
        }
      });
    } finally {
      if (mounted) {
        _updateAuthState(() {
          isLoading = false;
        });
      }
    }
  }
}
