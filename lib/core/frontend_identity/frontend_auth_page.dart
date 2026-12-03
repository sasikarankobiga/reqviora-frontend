import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app/theme.dart';
import '../../features/auth/presentation/auth_visual_shell.dart';
import 'frontend_identity.dart';
import 'frontend_code_boxes.dart';

/// All forms are real Flutter controls. Account data stays in this browser.
/// No external email is sent and this is not server authentication.
class FrontendAuthPage extends StatefulWidget {
  const FrontendAuthPage({super.key, required this.mode});
  final String mode;
  @override
  State<FrontendAuthPage> createState() => _FrontendAuthPageState();
}

class _FrontendAuthPageState extends State<FrontendAuthPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _pin = TextEditingController();
  String? _error;
  bool _obscure = true;
  bool _consent = false;
  String get mode => widget.mode;
  @override
  void dispose() {
    for (final c in [_name,_email,_password,_confirm,_pin]) { c.dispose(); }
    super.dispose();
  }
  void _submit() {
    if (!(_form.currentState?.validate() ?? false)) return;
    final auth = frontendIdentity;
    String? error;
    if (mode == 'register') {
      if (!_consent) { setState(() => _error = 'Accept the privacy and terms information.'); return; }
      error = auth.register(_name.text, _email.text, _password.text);
      if (error == null) { context.go('/verify-email'); return; }
    } else if (mode == 'login') {
      error = auth.signIn(_email.text, _password.text);
      if (error == null) { context.go('/projects'); return; }
      if (auth.pendingEmail != null) { context.go('/verify-email'); return; }
    } else if (mode == 'verify') {
      final email = auth.pendingEmail ?? _email.text;
      if (auth.verify(email, _pin.text)) { context.go('/login'); return; }
      error = 'The six-digit code does not match.';
    } else if (mode == 'forgot') {
      if (auth.beginReset(_email.text)) { context.go('/reset-password'); return; }
      error = 'This account is not saved in this browser.';
    } else if (mode == 'reset') {
      if (auth.resetPassword(auth.resetEmail ?? '', _pin.text, _password.text)) {
        context.go('/login'); return;
      }
      error = 'Check the local code and password (minimum eight characters).';
    }
    setState(() => _error = error);
  }

  Widget _field(String label, TextEditingController c, IconData icon,
      {bool required = true, bool password = false, TextInputType? type,
      int? maxLength}) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
      const SizedBox(height: 7),
      TextFormField(controller: c, keyboardType: type, maxLength: maxLength,
        obscureText: password && _obscure,
        validator: (v) => required && (v == null || v.trim().isEmpty) ? 'Required field' : null,
        decoration: InputDecoration(
          hintText: 'Enter ${label.toLowerCase()}',
          counterText: '', prefixIcon: Icon(icon, size: 20),
          suffixIcon: password ? IconButton(
            tooltip: _obscure ? 'Show password' : 'Hide password',
            icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
            onPressed: () => setState(() => _obscure = !_obscure),
          ) : null,
        ),
      ),
    ]),
  );

  @override
  Widget build(BuildContext context) {
    final registration = mode == 'register';
    final verify = mode == 'verify';
    final forgot = mode == 'forgot';
    final reset = mode == 'reset';
    final title = registration ? 'Create your account' : verify ? 'Verify your email'
      : forgot ? 'Forgot password?' : reset ? 'Reset password' : 'Welcome back';
    final subtitle = registration
      ? 'Get started with REQVIORA and design your next product.'
      : verify ? 'Confirm the six-digit verification code shown below.'
      : forgot ? 'Recover the account saved on this browser.'
      : reset ? 'Set a new password for your local account.'
      : 'Log in to your REQVIORA workspace';
    final illustration = registration ? AuthVisualKind.register : verify ? AuthVisualKind.verify
      : forgot || reset ? AuthVisualKind.forgot : AuthVisualKind.login;
    return Scaffold(body: AuthVisualShell(kind: illustration,
      content: Form(key: _form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const AuthBrandHeader(), const SizedBox(height: 38),
        Text(title, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 34, height: 1.18,
            fontWeight: FontWeight.w900, color: AppColors.ink)),
        const SizedBox(height: 9),
        Text(subtitle, textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: AppColors.muted, height: 1.5)),
        const SizedBox(height: 30),
        if (registration) _field('Full name', _name, Icons.person_outline),
        if (!verify && !reset) _field('Email address', _email, Icons.mail_outline,
          type: TextInputType.emailAddress),
        if (mode == 'login' || registration || reset) _field('Password', _password,
          Icons.lock_outline, password: true),
        if (registration) Padding(padding: const EdgeInsets.only(bottom: 14),
          child:TextFormField(controller:_confirm,obscureText:_obscure,
            validator:(v) => v != _password.text ? 'Passwords do not match' : null,
            decoration:const InputDecoration(labelText:'Confirm password',
              prefixIcon:Icon(Icons.lock_outline)))),
        if (registration) Padding(padding: const EdgeInsets.only(bottom: 18), child:
          FormField<bool>(initialValue: false, validator: (_) => _consent ? null : 'Accept the terms',
            builder: (state) => Row(children: [
              Checkbox(value: _consent, onChanged: (v) => setState(() => _consent = v ?? false)),
              const Expanded(child: Text('I agree to the Terms of Service and Privacy Policy',
                style: TextStyle(fontSize: 12))),
            ]))),
        if (verify || reset) ...[
          const Padding(padding:EdgeInsets.only(bottom:10),
            child:Text('Verification code',style:TextStyle(
              fontSize:13,fontWeight:FontWeight.w800))),
          FrontendCodeBoxes(controller:_pin),
          const SizedBox(height:12),
          if ((verify ? frontendIdentity.pendingCode : frontendIdentity.resetCode) != null)
            _localCode(verify ? frontendIdentity.pendingCode! : frontendIdentity.resetCode!),
          const SizedBox(height: 10),
        ],
        if (_error != null) Padding(padding: const EdgeInsets.only(bottom: 15),
          child: Text(_error!, style: const TextStyle(color: Color(0xFFB42336)))),
        if (mode == 'login') Align(alignment: Alignment.centerRight,
          child: TextButton(onPressed: () => context.go('/forgot-password'),
            child: const Text('Forgot password?'))),
        const SizedBox(height: 12),
        AuthGradientButton(onPressed: _submit, child: Text(registration ? 'Create account'
          : verify ? 'Verify email' : forgot ? 'Continue' : reset ? 'Update password' : 'Log in')),
        const SizedBox(height: 24),
        if (verify) TextButton.icon(onPressed: () {
          frontendIdentity.resendLocalCode(frontendIdentity.pendingEmail ?? '');
          setState(() {});
        }, icon: const Icon(Icons.refresh), label: const Text('Generate another local code')),
        if (mode == 'login') TextButton(onPressed: () => context.go('/register'),
          child: const Text('New to REQVIORA? Create account')),
        if (registration) TextButton(onPressed: () => context.go('/login'),
          child: const Text('Already have an account? Log in')),
        if (forgot || reset || verify) TextButton.icon(onPressed: () => context.go('/login'),
          icon: const Icon(Icons.arrow_back), label: const Text('Back to login')),
        const SizedBox(height: 18),
        const Text('This frontend stores accounts on this device only. No email is sent. '
          'Use a backend identity provider before deploying for real users.',
          style: TextStyle(fontSize: 10, color: AppColors.muted), textAlign: TextAlign.center),
      ])),
    ));
  }

  Widget _localCode(String code) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: const Color(0xFFF2EDFF),
      borderRadius: BorderRadius.circular(10)),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('LOCAL CODE — no email server is connected', style: TextStyle(
        color: AppColors.purple, fontSize: 10, fontWeight: FontWeight.w700)),
      SelectableText(code, style: const TextStyle(fontSize: 22,
        letterSpacing: 6, fontWeight: FontWeight.w900)),
    ]),
  );
}
