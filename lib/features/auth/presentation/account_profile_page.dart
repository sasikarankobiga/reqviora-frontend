import 'package:reqviora_frontend/l10n/language_settings.dart';
import 'package:flutter/material.dart';

import '../../privacy/presentation/policy_pages.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_session.dart';
import '../application/auth_providers.dart';
import '../domain/auth_error_message.dart';
import '../domain/auth_validation.dart';
import '../data/profile_image_picker_stub.dart'
    if (dart.library.html) '../data/profile_image_picker_web.dart';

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

  Future<void> _loadProfile() async {
    if (_busy || !authSession.authenticated) return;

    setState(() {
      _busy = true;
      _error = null;
    });

    final generation = authSession.generation;

    try {
      ref.invalidate(authenticatedProfileProvider);
      await ref.read(authenticatedProfileProvider.future);
      if (!mounted || generation != authSession.generation) return;
      setState(() {});
    } catch (error) {
      if (mounted && generation == authSession.generation) {
        setState(() => _error = authErrorMessage(error));
      }
    } finally {
      if (mounted && generation == authSession.generation) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _changeProfile(Future<bool> Function() action) async {
    if (_busy || !authSession.authenticated) return;
    final generation = authSession.generation;
    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });
    try {
      final changed = await action();
      if (!mounted || generation != authSession.generation) return;
      if (changed) {
        ref.invalidate(authenticatedProfileImageProvider);
        ref.invalidate(authenticatedProfileProvider);
        await ref.read(authenticatedProfileProvider.future);
        if (!mounted || generation != authSession.generation) return;
        setState(
          () => _notice = uiText(
            context,
            'Profile updated.',
            'சுயவிவரம் புதுப்பிக்கப்பட்டது.',
          ),
        );
      }
    } catch (error) {
      if (mounted && generation == authSession.generation) {
        setState(() => _error = authErrorMessage(error));
      }
    } finally {
      if (mounted && generation == authSession.generation) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _editName(String currentName) async {
    final generation = authSession.generation;
    var name = currentName;
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LocalizedUiText('Edit display name'),
        content: TextFormField(
          key: const ValueKey('profile-edit-name'),
          initialValue: currentName,
          maxLength: 200,
          onChanged: (value) => name = value,
          decoration: InputDecoration(
            labelText: uiText(context, 'Display name', 'காட்சிப் பெயர்'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const LocalizedUiText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, name.trim()),
            child: const LocalizedUiText('Save'),
          ),
        ],
      ),
    );
    if (!mounted || result == null || generation != authSession.generation) {
      return;
    }
    await _changeProfile(() async {
      await ref.read(authRepositoryProvider).updateProfile(result);
      return true;
    });
  }

  Future<void> _uploadImage() async {
    final generation = authSession.generation;
    await _changeProfile(() async {
      final selected = await pickProfileImage();
      if (!mounted ||
          selected == null ||
          generation != authSession.generation) {
        return false;
      }
      await ref
          .read(authRepositoryProvider)
          .uploadProfileImage(selected.name, selected.bytes);
      return true;
    });
  }

  Future<void> _removeImage() async {
    final generation = authSession.generation;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const LocalizedUiText('Remove profile image?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const LocalizedUiText('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const LocalizedUiText('Remove'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true || generation != authSession.generation) {
      return;
    }
    await _changeProfile(() async {
      await ref.read(authRepositoryProvider).deleteProfileImage();
      return true;
    });
  }

  Future<void> _submit() async {
    if (_busy || _confirmed) return;

    if (!widget.confirmChange && !authSession.authenticated) {
      return;
    }

    final generation = authSession.generation;

    if (!widget.confirmChange && !(_form.currentState?.validate() ?? false)) {
      return;
    }

    setState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });

    try {
      final repository = ref.read(authRepositoryProvider);

      if (widget.confirmChange) {
        await repository.confirmEmailChange(widget.token);

        if (!mounted) return;

        setState(() {
          _confirmed = true;
          _notice = 'Email changed. Sign in with your new email address.';
        });
      } else {
        await repository.requestEmailChange(_email.text);

        if (!mounted || generation != authSession.generation) return;

        setState(() {
          _notice =
              'Confirmation request accepted. Check your new email '
              'address for the confirmation link.';
        });
      }
    } catch (error) {
      if (mounted &&
          (widget.confirmChange || generation == authSession.generation)) {
        setState(() => _error = authErrorMessage(error));
      }
    } finally {
      if (mounted &&
          (widget.confirmChange || generation == authSession.generation)) {
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final centralizedProfile =
        !widget.confirmChange && authSession.authenticated
        ? ref.watch(authenticatedProfileProvider)
        : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(uiText(context, widget.confirmChange ? 'Confirm email change' : 'My account',
          widget.confirmChange ? 'மின்னஞ்சல் மாற்றத்தை உறுதிசெய்' : 'எனது கணக்கு')),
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
                            ? 'Confirm your new email address'
                            : 'Account profile',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 16),
                      if (!widget.confirmChange) ...[
                        if (authSession.authenticated) ...[
                          OutlinedButton.icon(
                            onPressed: _busy
                                ? null
                                : () => context.push('/ai-jobs'),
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
                            onPressed: _busy
                                ? null
                                : () => context.push('/administration'),
                            icon: const Icon(Icons.admin_panel_settings),
                            label: const LocalizedUiText('Administration'),
                          ),
                          const SizedBox(height: 12),
                        ],
                        OutlinedButton.icon(
                          onPressed: _busy || !authSession.authenticated
                              ? null
                              : _loadProfile,
                          icon: const Icon(Icons.refresh),
                          label: const LocalizedUiText('Load account profile'),
                        ),
                        if (centralizedProfile != null) ...[
                          const SizedBox(height: 12),
                          centralizedProfile.when(
                            data: (profile) => Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Center(
                                  child: CircleAvatar(
                                    radius: 38,
                                    child: profile.avatarUrl == null
                                        ? Text(profile.initials)
                                        : ref
                                              .watch(
                                                authenticatedProfileImageProvider,
                                              )
                                              .when(
                                                data: (bytes) => bytes == null
                                                    ? Text(profile.initials)
                                                    : ClipOval(
                                                        child: Image.memory(
                                                          bytes,
                                                          width: 76,
                                                          height: 76,
                                                          fit: BoxFit.cover,
                                                          errorBuilder:
                                                              (_, _, _) => Text(
                                                                profile
                                                                    .initials,
                                                              ),
                                                        ),
                                                      ),
                                                error: (_, _) =>
                                                    Text(profile.initials),
                                                loading: () =>
                                                    const CircularProgressIndicator(),
                                              ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      key: const ValueKey('profile-edit'),
                                      onPressed: _busy
                                          ? null
                                          : () =>
                                                _editName(profile.displayName),
                                      icon: const Icon(Icons.edit_outlined),
                                      label: const LocalizedUiText(
                                        'Edit profile',
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      key: const ValueKey('profile-upload'),
                                      onPressed: _busy ? null : _uploadImage,
                                      icon: const Icon(
                                        Icons.photo_camera_outlined,
                                      ),
                                      label: const LocalizedUiText(
                                        'Upload image',
                                      ),
                                    ),
                                    if (profile.avatarUrl != null)
                                      TextButton(
                                        key: const ValueKey(
                                          'profile-remove-image',
                                        ),
                                        onPressed: _busy ? null : _removeImage,
                                        child: const LocalizedUiText(
                                          'Remove image',
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  profile.displayName,
                                  key: const ValueKey('account-display-name'),
                                ),
                                Text(profile.email),
                                if (profile.referenceId case final reference?)
                                  SelectableText(reference),
                              ],
                            ),
                            error: (error, _) => Text(authErrorMessage(error)),
                            loading: () => const LinearProgressIndicator(),
                          ),
                        ],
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
                          validator: AuthValidation.validateEmail,
                          decoration: InputDecoration(
                            labelText: uiText(
                              context,
                              'New email address',
                              'புதிய மின்னஞ்சல் முகவரி',
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Your email will only change after you confirm '
                          'the secure link sent to your new address.',
                        ),
                      ] else
                        Text(
                          widget.token.isEmpty
                              ? 'Open the confirmation link from your email.'
                              : 'Confirm the requested email change.',
                        ),
                      const SizedBox(height: 20),
                      FilledButton(
                        key: const ValueKey('account-email-submit'),
                        onPressed:
                            _busy ||
                                _confirmed ||
                                (widget.confirmChange && widget.token.isEmpty)
                            ? null
                            : _submit,
                        child: Text(
                          _busy
                              ? 'Processing...'
                              : widget.confirmChange
                              ? 'Confirm email change'
                              : 'Request email change',
                        ),
                      ),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              _error!,
                              style: const TextStyle(color: Colors.red),
                            ),
                          ),
                        ),
                      if (_notice != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(_notice!),
                          ),
                        ),
                      TextButton(
                        onPressed: _busy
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
