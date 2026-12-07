import 'package:flutter/material.dart';

import '../../../../core/auth/auth_session.dart';
import '../../../../l10n/language_settings.dart';
import '../../data/repositories/admin_mfa_repository.dart';

/// Supervisor-initiated administrator MFA recovery.
/// Backend authorization remains mandatory.
class AdminMfaRecoveryPage extends StatefulWidget {
  const AdminMfaRecoveryPage({
    super.key,
    required this.repository,
    required this.canRequestRecovery,
  });

  final AdminMfaRepository repository;

  /// Must originate from verified permissions during route integration.
  final bool canRequestRecovery;

  @override
  State<AdminMfaRecoveryPage> createState() => _AdminMfaRecoveryPageState();
}

class _AdminMfaRecoveryPageState extends State<AdminMfaRecoveryPage> {
  final _email = TextEditingController();

  late final int _sessionGeneration;

  bool _busy = false;
  bool _confirmed = false;
  bool _blocked = false;

  String? _message;
  String? _error;

  bool get _authorized =>
      widget.canRequestRecovery &&
      authSession.authenticated &&
      authSession.generation == _sessionGeneration;

  @override
  void initState() {
    super.initState();

    _sessionGeneration = authSession.generation;
    _blocked = !_authorized;

    authSession.generationListenable.addListener(_checkAuthorization);
  }

  @override
  void didUpdateWidget(covariant AdminMfaRecoveryPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _checkAuthorization();
  }

  void _checkAuthorization() {
    if (!_authorized && !_blocked) {
      _invalidate();
    }
  }

  void _invalidate() {
    if (!mounted) return;

    _email.clear();

    setState(() {
      _blocked = true;
      _busy = false;
      _confirmed = false;
      _message = null;
      _error = null;
    });
  }

  bool _guard() {
    if (!mounted || _blocked) return false;

    if (!_authorized) {
      _invalidate();
      return false;
    }

    return true;
  }

  Future<void> _submit() async {
    if (!_guard() || _busy || !_confirmed) return;

    final email = _email.text.trim();

    if (email.length > 320 ||
        !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email)) {
      setState(() {
        _error = 'Enter a valid administrator email address.';
        _message = null;
      });

      return;
    }

    setState(() {
      _busy = true;
      _confirmed = false;
      _error = null;
      _message = null;
    });

    try {
      await widget.repository.requestRecovery(adminEmail: email);

      if (!_guard()) return;

      _email.clear();

      setState(() {
        _message = 'If eligible, secure recovery instructions will be sent.';
      });
    } catch (_) {
      if (!_guard()) return;

      setState(() {
        _error =
            'Unable to request recovery. Check your authorization and retry.';
      });
    } finally {
      if (_guard()) {
        setState(() => _busy = false);
      }
    }
  }

  String _recoveryNotice(String message) {
    const translations = <String, String>{
      'Enter a valid administrator email address.':
          'சரியான நிர்வாகி மின்னஞ்சல் முகவரியை உள்ளிடவும்.',
      'If eligible, secure recovery instructions will be sent.':
          'தகுதி இருந்தால் பாதுகாப்பான மீட்பு வழிமுறைகள் அனுப்பப்படும்.',
      'Unable to request recovery. Check your authorization and retry.':
          'மீட்பைக் கோர முடியவில்லை. உங்கள் அனுமதியைச் சரிபார்த்து மீண்டும் முயலவும்.',
    };
    return uiText(context, message, translations[message] ?? message);
  }

  @override
  Widget build(BuildContext context) {
    final denied = _blocked || !_authorized;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          uiText(context, 'Administrator MFA recovery', 'நிர்வாகி MFA மீட்பு'),
        ),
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
                  if (denied)
                    Text(
                      uiText(
                        context,
                        'Recovery permission is required.',
                        'மீட்பு அனுமதி தேவை.',
                      ),
                      key: const ValueKey('admin-recovery-denied'),
                    )
                  else ...[
                    const Icon(Icons.admin_panel_settings_outlined, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      uiText(
                        context,
                        'Request secure MFA recovery',
                        'பாதுகாப்பான MFA மீட்பைக் கோரவும்',
                      ),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      uiText(
                        context,
                        'Request recovery only for an authorized administrator who has lost authenticator access.',
                        'அங்கீகாரச் செயலியை அணுக முடியாத அங்கீகரிக்கப்பட்ட நிர்வாகிக்கு மட்டும் மீட்பைக் கோரவும்.',
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (_busy)
                      LinearProgressIndicator(
                        semanticsLabel: uiText(
                          context,
                          'Recovery request in progress',
                          'மீட்புக் கோரிக்கை நடைபெறுகிறது',
                        ),
                      ),
                    if (_error != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _recoveryNotice(_error!),
                            key: const ValueKey('admin-recovery-error'),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                    if (_message != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            _recoveryNotice(_message!),
                            key: const ValueKey('admin-recovery-success'),
                          ),
                        ),
                      ),
                    TextField(
                      key: const ValueKey('admin-recovery-email'),
                      controller: _email,
                      enabled: !_busy,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      enableSuggestions: false,
                      decoration: InputDecoration(
                        labelText: uiText(
                          context,
                          'Target administrator email',
                          'மீட்பு தேவைப்படும் நிர்வாகியின் மின்னஞ்சல்',
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) {
                        if (!_guard()) return;

                        setState(() {
                          _confirmed = false;
                          _error = null;
                          _message = null;
                        });
                      },
                    ),
                    const SizedBox(height: 12),
                    CheckboxListTile(
                      key: const ValueKey('admin-recovery-confirm'),
                      contentPadding: EdgeInsets.zero,
                      value: _confirmed,
                      onChanged:
                          _busy
                              ? null
                              : (value) {
                                if (!_guard()) return;

                                setState(() {
                                  _confirmed = value ?? false;
                                });
                              },
                      title: Text(
                        uiText(
                          context,
                          'I confirm this recovery request is authorized.',
                          'இந்த மீட்புக் கோரிக்கை அங்கீகரிக்கப்பட்டது என்பதை உறுதிப்படுத்துகிறேன்.',
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const ValueKey('admin-recovery-submit'),
                      onPressed: _busy || !_confirmed ? null : _submit,
                      child: Text(
                        uiText(
                          context,
                          'Request MFA recovery',
                          'MFA மீட்பைக் கோரவும்',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      uiText(
                        context,
                        'Recovery does not bypass administrator MFA. The recipient must complete secure enrollment.',
                        'மீட்பு நிர்வாகி MFA பாதுகாப்பைத் தவிர்க்காது. பெறுநர் பாதுகாப்பான பதிவை முடிக்க வேண்டும்.',
                      ),
                    ),
                  ],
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
    authSession.generationListenable.removeListener(_checkAuthorization);
    _email.dispose();

    super.dispose();
  }
}
