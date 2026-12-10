part of 'auth_page.dart';

extension _AuthPageVerification on _AuthPageState {
  List<Widget> _buildVerificationFields(BuildContext context) => [
    // Confirm password is visible only in registration.
    if (isRegister) ...[
      const SizedBox(height: 16),

      TextFormField(
        key: const ValueKey('auth-confirm-password'),
        controller: confirmPasswordController,
        enabled: !isLoading && !registrationComplete,
        obscureText: !showConfirmPassword,
        autofillHints: const [AutofillHints.newPassword],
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
                      _updateAuthState(() {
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
                    _updateAuthState(() {
                      showAuthenticatorCode = !showAuthenticatorCode;

                      if (!showAuthenticatorCode) {
                        useRecoveryCode = false;
                        otpController.clear();
                      }
                    });
                    if (showAuthenticatorCode) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted && showAuthenticatorCode) {
                          otpFocus.requestFocus();
                        }
                      });
                    }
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
        keyboardType:
            useRecoveryCode ? TextInputType.text : TextInputType.number,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => submitForm(),
        autofillHints:
            useRecoveryCode ? null : const [AutofillHints.oneTimeCode],
        inputFormatters: [
          if (!useRecoveryCode) FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(useRecoveryCode ? 10 : 6),
        ],
        decoration: InputDecoration(
          labelText:
              useRecoveryCode
                  ? uiText(context, 'Recovery code', 'மீட்புக் குறியீடு')
                  : uiText(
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
                : useRecoveryCode
                ? 'Enter a saved recovery code.'
                : 'Enter the code from your authenticator app.',
            emailOtpRequired
                ? 'ஆறு இலக்க உள்நுழைவுக் குறியீட்டை உள்ளிடவும்.'
                : useRecoveryCode
                ? 'சேமித்த மீட்புக் குறியீட்டை உள்ளிடவும்.'
                : 'அங்கீகார செயலியிலுள்ள குறியீட்டை உள்ளிடவும்.',
          ),
          helperMaxLines: 2,
          prefixIcon: const Icon(Icons.security_outlined),
        ),
        validator: (value) {
          if (_requestingNewCode) return null;
          final code = (value ?? '').trim();

          if (useRecoveryCode) {
            if (RegExp(r'^[0-9a-fA-F]{10}$').hasMatch(code)) return null;
            return uiText(
              context,
              'Enter a valid 10-character recovery code',
              'சரியான 10 எழுத்து மீட்புக் குறியீட்டை உள்ளிடவும்',
            );
          }
          if (RegExp(r'^\d{6}$').hasMatch(code)) return null;
          return uiText(
            context,
            'Enter a valid 6-digit code',
            'சரியான 6 இலக்கக் குறியீட்டை உள்ளிடவும்',
          );
        },
      ),
      if (showAuthenticatorCode)
        TextButton(
          key: const ValueKey('auth-toggle-recovery-code'),
          onPressed:
              isLoading
                  ? null
                  : () {
                    _updateAuthState(() {
                      useRecoveryCode = !useRecoveryCode;
                      otpController.clear();
                      errorMessage = null;
                    });
                    otpFocus.requestFocus();
                  },
          child:
              useRecoveryCode
                  ? Text(
                    uiText(
                      context,
                      'Use an authenticator code',
                      'அங்கீகாரக் குறியீட்டைப் பயன்படுத்தவும்',
                    ),
                  )
                  : Text(
                    uiText(
                      context,
                      'Use a recovery code',
                      'மீட்புக் குறியீட்டைப் பயன்படுத்தவும்',
                    ),
                  ),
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
                ? SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    semanticsLabel: uiText(
                      context,
                      'Authentication in progress',
                      'அங்கீகாரம் நடைபெறுகிறது',
                    ),
                  ),
                )
                : Text(
                  isRegister
                      ? uiText(context, 'Create Account', 'கணக்கை உருவாக்கு')
                      : uiText(context, 'Sign In', 'உள்நுழைக'),
                ),
      ),
    ),

    const SizedBox(height: 14),
  ];
}
