part of 'account_profile_page.dart';

extension _AccountProfileActions on _AccountProfilePageState {
  Future<void> _loadProfile() async {
    if (_busy || !authSession.authenticated) return;

    _updateState(() {
      _busy = true;
      _error = null;
    });

    final generation = authSession.generation;

    try {
      ref.invalidate(authenticatedProfileProvider);
      await ref.read(authenticatedProfileProvider.future);
      if (!mounted || generation != authSession.generation) return;
      _updateState(() {});
    } catch (error) {
      if (mounted && generation == authSession.generation) {
        _updateState(() => _error = authErrorMessage(error));
      }
    } finally {
      if (mounted && generation == authSession.generation) {
        _updateState(() => _busy = false);
      }
    }
  }

  Future<void> _changeProfile(Future<bool> Function() action) async {
    if (_busy || !authSession.authenticated) return;
    final generation = authSession.generation;
    _updateState(() {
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
        _updateState(
          () =>
              _notice = uiText(
                context,
                'Profile updated.',
                'சுயவிவரம் புதுப்பிக்கப்பட்டது.',
              ),
        );
      }
    } catch (error) {
      if (mounted && generation == authSession.generation) {
        _updateState(() => _error = authErrorMessage(error));
      }
    } finally {
      if (mounted && generation == authSession.generation) {
        _updateState(() => _busy = false);
      }
    }
  }

  Future<void> _editName(String currentName) async {
    final generation = authSession.generation;
    var name = currentName;
    final result = await showDialog<String>(
      context: context,
      builder:
          (context) => AlertDialog(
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
      builder:
          (context) => AlertDialog(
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

    _updateState(() {
      _busy = true;
      _error = null;
      _notice = null;
    });

    try {
      final repository = ref.read(authRepositoryProvider);

      if (widget.confirmChange) {
        await repository.confirmEmailChange(widget.token);

        if (!mounted) return;

        _updateState(() {
          _confirmed = true;
          _notice = 'Email changed. Sign in with your new email address.';
        });
      } else {
        await repository.requestEmailChange(_email.text);

        if (!mounted || generation != authSession.generation) return;

        _updateState(() {
          _notice =
              'Confirmation request accepted. Check your new email '
              'address for the confirmation link.';
        });
      }
    } catch (error) {
      if (mounted &&
          (widget.confirmChange || generation == authSession.generation)) {
        _updateState(() => _error = authErrorMessage(error));
      }
    } finally {
      if (mounted &&
          (widget.confirmChange || generation == authSession.generation)) {
        _updateState(() => _busy = false);
      }
    }
  }
}
