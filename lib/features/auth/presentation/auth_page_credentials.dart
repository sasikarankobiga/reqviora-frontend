part of 'auth_page.dart';

extension _AuthPageCredentials on _AuthPageState {
  List<Widget> _buildCredentialFields(BuildContext context) => [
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
    const Align(alignment: Alignment.centerRight, child: LanguageSwitcher()),

    Text(
      uiText(
        context,
        isRegister
            ? 'Get started with REQVIORA and build your next product with a structured second brain.'
            : 'Log in to your REQVIORA account',
        isRegister
            ? 'REQVIORA உடன் உங்கள் அடுத்த தயாரிப்பை உருவாக்கத் தொடங்குங்கள்.'
            : 'உங்கள் REQVIORA கணக்கில் உள்நுழையவும்',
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
        child: Text(
          uiText(
            context,
            'Design preview only. Authentication requires the backend; open the demo workspace to explore safely.',
            'இது வடிவமைப்பு முன்னோட்டம். உள்நுழைய பின்தளம் தேவை. முயன்று பார்க்க மாதிரிப் பணியிடத்தைத் திறக்கவும்.',
          ),
          style: const TextStyle(fontSize: 12, color: AppColors.purple),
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
        labelText: uiText(context, 'Email address', 'மின்னஞ்சல் முகவரி'),
        hintText: uiText(
          context,
          'Enter your email address',
          'உங்கள் மின்னஞ்சல் முகவரியை உள்ளிடவும்',
        ),
        prefixIcon: const Icon(Icons.mail_outline_rounded),
      ),
      validator:
          (value) =>
              localizedValidation(context, AuthValidation.validateEmail(value)),
    ),

    const SizedBox(height: 16),

    // Password field.
    TextFormField(
      key: const ValueKey('auth-password'),
      controller: passwordController,
      enabled: !isLoading && !registrationComplete,
      obscureText: !showPassword,
      textInputAction: isRegister ? TextInputAction.next : TextInputAction.done,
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
                  ? uiText(context, 'Hide password', 'கடவுச்சொல்லை மறைக்கவும்')
                  : uiText(
                    context,
                    'Show password',
                    'கடவுச்சொல்லைக் காட்டவும்',
                  ),
          onPressed:
              isLoading
                  ? null
                  : () {
                    _updateAuthState(() {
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
  ];
}
