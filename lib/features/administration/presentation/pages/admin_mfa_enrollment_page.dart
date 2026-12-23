import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/auth/auth_session.dart';
import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import '../../data/repositories/admin_mfa_repository.dart';
import 'admin_mfa_qr.dart';
part 'admin_mfa_enrollment_fields.dart';

/// Dedicated signed-out enrollment UI for administrator MFA.
/// This page must not replace normal account MFA or admin login MFA.
class AdminMfaEnrollmentPage extends StatefulWidget {
  const AdminMfaEnrollmentPage({
    super.key,
    required this.repository,
    required this.onReturnToSignIn,
    this.initialCredential = '',
  });
  final AdminMfaRepository repository;
  final VoidCallback onReturnToSignIn;
  final String initialCredential;
  @override
  State<AdminMfaEnrollmentPage> createState() => _AdminMfaEnrollmentPageState();
}

class _AdminMfaEnrollmentPageState extends State<AdminMfaEnrollmentPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _token = TextEditingController();
  final _code = TextEditingController();
  final _codeFocus = FocusNode();
  late final int _sessionGeneration;
  late final Timer _sessionGuard;
  final _provisionAge = Stopwatch();
  AdminMfaProvision? _provision;
  String? _credential;
  String? _message;
  String? _error;
  bool _busy = false;
  bool _savedCodes = false;
  bool _verified = false;
  bool _blocked = false;
  bool get _validSession =>
      !authSession.authenticated &&
      authSession.generation == _sessionGeneration;
  @override
  void initState() {
    super.initState();
    _sessionGeneration = authSession.generation;
    _blocked = authSession.authenticated;
    if (!_blocked &&
        widget.initialCredential.length >= 32 &&
        widget.initialCredential.length <= 512 &&
        !RegExp(r'\s').hasMatch(widget.initialCredential)) {
      _token.text = widget.initialCredential;
    }
    _sessionGuard = Timer.periodic(const Duration(milliseconds: 250), (_) {
      if (mounted && !_validSession && !_blocked) {
        _invalidate();
      } else if (mounted &&
          !_busy &&
          _provision?.expiresAt != null &&
          _provisionAge.elapsed >=
              _provision!.expiresAt!.difference(_provision!.serverTimeUtc!)) {
        _clearSensitiveData();
        setState(() {
          _error =
              'MFA setup expired. Request a fresh credential and scan its new QR code.';
        });
      }
    });
  }

  void _clearSensitiveData() {
    _provisionAge.stop();
    _provisionAge.reset();
    _email.clear();
    _password.clear();
    _token.clear();
    _code.clear();
    _credential = null;
    _provision = null;
    _savedCodes = false;
  }

  void _invalidate() {
    if (!mounted) return;
    _clearSensitiveData();
    setState(() {
      _busy = false;
      _blocked = true;
      _verified = false;
      _message = null;
      _error = null;
    });
  }

  bool _guard() {
    if (!mounted || _blocked) return false;
    if (!_validSession) {
      _invalidate();
      return false;
    }
    return true;
  }

  void _startRequest() {
    setState(() {
      _busy = true;
      _error = null;
      _message = null;
    });
  }

  Future<void> _requestBootstrap() async {
    if (!_guard() || _busy || _provision != null || _verified) return;
    final email = _email.text.trim();
    final password = _password.text;
    _startRequest();
    _password.clear();
    try {
      await widget.repository.requestBootstrap(
        email: email,
        password: password,
      );
      if (!_guard()) return;
      setState(() {
        _message =
            'If eligible, enrollment instructions will be sent securely.';
      });
    } catch (error) {
      if (!_guard()) return;
      _showFailure(
        error,
        'Unable to request enrollment. Check your details and retry.',
      );
    } finally {
      if (_guard()) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _requestProvision() async {
    if (!_guard() || _busy || _provision != null || _verified) return;
    final credential = _token.text;
    _startRequest();
    _token.clear();
    _password.clear();
    try {
      final result = await widget.repository.provision(token: credential);
      if (!_guard()) return;
      setState(() {
        _credential = credential;
        _provision = result;
        _provisionAge.reset();
        _provisionAge.start();
        _savedCodes = false;
        _email.clear();
      });
    } catch (error) {
      if (!_guard()) return;
      _showFailure(
        error,
        'Unable to provision MFA. Check your enrollment credential.',
      );
    } finally {
      if (_guard()) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _verify() async {
    if (!_guard() || _busy || !_savedCodes || _verified) return;
    final credential = _credential;
    if (credential == null || _provision == null) return;
    final code = _code.text;
    _codeFocus.unfocus();
    _startRequest();
    _code.clear();
    try {
      await widget.repository.verify(token: credential, code: code);
      if (!_guard()) return;
      _clearSensitiveData();
      setState(() {
        _verified = true;
        _message = 'Administrator MFA verification completed.';
      });
    } catch (error) {
      if (!_guard()) return;
      _showFailure(
        error,
        'Verification failed. Check the authenticator code and retry.',
      );
    } finally {
      if (_guard()) {
        setState(() => _busy = false);
      }
    }
  }

  void _returnToSignIn() {
    if (_busy) return;
    _invalidate();
    widget.onReturnToSignIn();
  }

  void _confirmSavedCodes(bool? value) {
    setState(() => _savedCodes = value ?? false);
  }

  void _showFailure(Object error, String fallback) {
    final status = error is ApiException ? error.statusCode : null;
    if (status == 401) {
      _invalidate();
      return;
    }
    setState(() {
      _error = switch (status ?? -1) {
        0 => 'Connection interrupted. Check your connection and try again.',
        429 => 'Too many requests. Wait before trying again.',
        >= 500 => 'Enrollment service unavailable. Try again shortly.',
        _ => fallback,
      };
    });
  }

  String _enrollmentNotice(String message) {
    const translations = <String, String>{
      'If eligible, enrollment instructions will be sent securely.':
          'தகுதி இருந்தால் பதிவு வழிமுறைகள் பாதுகாப்பாக அனுப்பப்படும்.',
      'Unable to request enrollment. Check your details and retry.':
          'பதிவைக் கோர முடியவில்லை. விவரங்களைச் சரிபார்த்து மீண்டும் முயலவும்.',
      'Unable to provision MFA. Check your enrollment credential.':
          'MFA அமைக்க முடியவில்லை. பதிவு சான்றைச் சரிபார்க்கவும்.',
      'Administrator MFA verification completed.':
          'நிர்வாகி MFA சரிபார்ப்பு முடிந்தது.',
      'Verification failed. Check the authenticator code and retry.':
          'சரிபார்ப்பு தோல்வியடைந்தது. அங்கீகாரக் குறியீட்டைச் சரிபார்த்து மீண்டும் முயலவும்.',
      'Connection interrupted. Check your connection and try again.':
          'இணைப்பு துண்டிக்கப்பட்டது. இணைப்பைச் சரிபார்த்து மீண்டும் முயலவும்.',
      'Too many requests. Wait before trying again.':
          'அதிக கோரிக்கைகள். சிறிது நேரம் காத்திருந்து மீண்டும் முயலவும்.',
      'Enrollment service unavailable. Try again shortly.':
          'பதிவு சேவை தற்போது கிடைக்கவில்லை. சிறிது நேரத்தில் மீண்டும் முயலவும்.',
      'MFA setup expired. Request a fresh credential and scan its new QR code.':
          'MFA அமைப்பு காலாவதியானது. புதிய சான்றைக் கோரி அதன் புதிய QR குறியீட்டை ஸ்கேன் செய்யவும்.',
    };
    return uiText(context, message, translations[message] ?? message);
  }

  @override
  Widget build(BuildContext context) {
    final blocked = _blocked || !_validSession;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          uiText(context, 'Administrator MFA setup', 'நிர்வாகி MFA அமைப்பு'),
        ),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (blocked)
                    Text(
                      uiText(
                        context,
                        'The session changed. Return to sign in.',
                        'அமர்வு மாறிவிட்டது. உள்நுழைவுக்குத் திரும்பவும்.',
                      ),
                    )
                  else ...[
                    if (_busy)
                      LinearProgressIndicator(
                        semanticsLabel: uiText(
                          context,
                          'MFA request in progress',
                          'MFA கோரிக்கை நடைபெறுகிறது',
                        ),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _enrollmentNotice(_error!),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    if (_message != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(_enrollmentNotice(_message!)),
                        ),
                      ),
                    if (_verified)
                      Text(
                        uiText(
                          context,
                          'Sign in again using your administrator credentials.',
                          'நிர்வாகி சான்றுகளைப் பயன்படுத்தி மீண்டும் உள்நுழையவும்.',
                        ),
                      )
                    else if (_provision != null)
                      ..._provisionContent(_provision!)
                    else
                      ..._initialContent(),
                  ],
                  const SizedBox(height: 20),
                  OutlinedButton(
                    key: const ValueKey('admin-enrollment-return'),
                    onPressed: _busy && !blocked ? null : _returnToSignIn,
                    child: Text(
                      uiText(
                        context,
                        'Return to sign in',
                        'உள்நுழைவுக்குத் திரும்பவும்',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _sessionGuard.cancel();
    _credential = null;
    _provision = null;
    _email.dispose();
    _password.dispose();
    _token.dispose();
    _code.dispose();
    _codeFocus.dispose();
    super.dispose();
  }
}
