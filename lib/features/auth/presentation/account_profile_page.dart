import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:flutter/material.dart';

import '../../privacy/presentation/policy_pages.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_session.dart';
import '../application/auth_providers.dart';
import '../domain/auth_error_message.dart';
import 'profile_localized_errors.dart';
import 'profile_localized_notices.dart';
import '../domain/auth_validation.dart';
import '../data/profile_image_picker_stub.dart'
    if (dart.library.js_interop) '../data/profile_image_picker_web.dart';

part 'account_profile_actions.dart';
part 'account_profile_details.dart';

class AccountProfilePage extends ConsumerStatefulWidget {
  const AccountProfilePage({
    super.key,
    this.confirmChange = false,
    this.token = '',
  });

  final bool confirmChange;
  final String token;

  @override
  ConsumerState<AccountProfilePage> createState() => _AccountProfilePageState();
}

class _AccountProfilePageState extends ConsumerState<AccountProfilePage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();

  bool _busy = false;
  bool _confirmed = false;
  String? _error;
  String? _notice;
  int _generation = authSession.generation;

  @override
  void initState() {
    super.initState();
    authSession.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (!mounted || _generation == authSession.generation) return;

    _generation = authSession.generation;

    if (widget.confirmChange) return;

    _email.clear();

    setState(() {
      _error = null;
      _notice = null;
      _busy = false;
    });
  }

  @override
  void dispose() {
    authSession.removeListener(_sessionChanged);
    _email.dispose();
    super.dispose();
  }

  void _updateState(VoidCallback action) => setState(action);

  @override
  Widget build(BuildContext context) {
    final centralizedProfile =
        !widget.confirmChange && authSession.authenticated
            ? ref.watch(authenticatedProfileProvider)
            : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          uiText(
            context,
            widget.confirmChange ? 'Confirm email change' : 'My account',
            widget.confirmChange
                ? 'மின்னஞ்சல் மாற்றத்தை உறுதிசெய்'
                : 'எனது கணக்கு',
          ),
        ),
        actions: const [LanguageSwitcher(), SizedBox(width: 8)],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: _form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        widget.confirmChange
                            ? uiText(
                              context,
                              'Confirm your new email address',
                              'உங்கள் புதிய மின்னஞ்சல் முகவரியை உறுதிப்படுத்தவும்',
                            )
                            : uiText(
                              context,
                              'Account profile',
                              'கணக்கு சுயவிவரம்',
                            ),
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      if (!widget.confirmChange) ...[
                        if (authSession.authenticated) ...[
                          OutlinedButton.icon(
                            onPressed:
                                _busy ? null : () => context.push('/ai-jobs'),
                            icon: const Icon(Icons.auto_awesome),
                            label: Text(
                              uiText(
                                context,
                                'AI Job Monitor',
                                'AI வேலை கண்காணிப்பு',
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            onPressed:
                                _busy
                                    ? null
                                    : () => context.push('/administration'),
                            icon: const Icon(Icons.admin_panel_settings),
                            label: const LocalizedUiText('Administration'),
                          ),
                          const SizedBox(height: 12),
                        ],
                        OutlinedButton.icon(
                          onPressed:
                              _busy || !authSession.authenticated
                                  ? null
                                  : _loadProfile,
                          icon: const Icon(Icons.refresh),
                          label: const LocalizedUiText('Load account profile'),
                        ),
                        if (centralizedProfile != null)
                          ..._buildProfileDetails(context),
                        const Divider(height: 32),
                        const Align(
                          alignment: Alignment.centerLeft,
                          child: PolicyCenterLink(),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: OutlinedButton.icon(
                            key: const ValueKey('privacy-center-link'),
                            onPressed: () => context.go('/privacy'),
                            icon: const Icon(Icons.privacy_tip_outlined),
                            label: Text(
                              uiText(
                                context,
                                'Privacy Center',
                                'தனியுரிமை மையம்',
                              ),
                            ),
                          ),
                        ),
                        const LocalizedUiText('Change email address'),
                        const SizedBox(height: 12),
                        TextFormField(
                          key: const ValueKey('account-new-email'),
                          controller: _email,
                          enabled: !_busy,
                          keyboardType: TextInputType.emailAddress,
                          validator:
                              (value) => localizedValidation(
                                context,
                                AuthValidation.validateEmail(value),
                              ),
                          decoration: InputDecoration(
                            labelText: uiText(
                              context,
                              'New email address',
                              'புதிய மின்னஞ்சல் முகவரி',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          localizedProfileNotice(
                            context,
                            'Your email will only change after you confirm '
                            'the secure link sent to your new address.',
                          ),
                        ),
                      ] else
                        Text(
                          widget.token.isEmpty
                              ? uiText(
                                context,
                                'Open the confirmation link from your email.',
                                'மின்னஞ்சலில் உள்ள உறுதிப்படுத்தல் இணைப்பைத் திறக்கவும்.',
                              )
                              : uiText(
                                context,
                                'Confirm the requested email change.',
                                'கோரப்பட்ட மின்னஞ்சல் மாற்றத்தை உறுதிப்படுத்தவும்.',
                              ),
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const ValueKey('account-email-submit'),
                        onPressed:
                            _busy ||
                                    _confirmed ||
                                    (widget.confirmChange &&
                                        widget.token.isEmpty)
                                ? null
                                : _submit,
                        child: Text(
                          _busy
                              ? uiText(
                                context,
                                'Processing...',
                                'செயலாக்கப்படுகிறது...',
                              )
                              : widget.confirmChange
                              ? uiText(
                                context,
                                'Confirm email change',
                                'மின்னஞ்சல் மாற்றத்தை உறுதிசெய்',
                              )
                              : uiText(
                                context,
                                'Request email change',
                                'மின்னஞ்சல் மாற்றத்தைக் கோரவும்',
                              ),
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              localizedProfileError(context, _error!),
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                      if (_notice != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              localizedProfileNotice(context, _notice!),
                            ),
                          ),
                        ),
                      TextButton(
                        onPressed:
                            _busy
                                ? null
                                : () => context.go(
                                  authSession.authenticated
                                      ? '/projects'
                                      : '/login',
                                ),
                        child: const LocalizedUiText('Return to REQVIORA'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
