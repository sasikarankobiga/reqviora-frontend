part of 'account_profile_page.dart';

extension _AccountProfileDetails on _AccountProfilePageState {
  List<Widget> _buildProfileDetails(BuildContext context) {
    final centralizedProfile = ref.watch(authenticatedProfileProvider);

    return [
      const SizedBox(height: 12),
      centralizedProfile.when(
        data:
            (profile) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: CircleAvatar(
                    radius: 38,
                    child:
                        profile.avatarUrl == null
                            ? Text(profile.initials)
                            : ref
                                .watch(authenticatedProfileImageProvider)
                                .when(
                                  data:
                                      (bytes) =>
                                          bytes == null
                                              ? Text(profile.initials)
                                              : ClipOval(
                                                child: Image.memory(
                                                  bytes,
                                                  semanticLabel: uiText(
                                                    context,
                                                    'Profile image',
                                                    'சுயவிவரப் படம்',
                                                  ),
                                                  width: 76,
                                                  height: 76,
                                                  fit: BoxFit.cover,
                                                  errorBuilder:
                                                      (_, _, _) => Text(
                                                        profile.initials,
                                                      ),
                                                ),
                                              ),
                                  error: (_, _) => Text(profile.initials),
                                  loading:
                                      () => CircularProgressIndicator(
                                        semanticsLabel: uiText(
                                          context,
                                          'Loading profile image',
                                          'சுயவிவரப் படம் ஏற்றப்படுகிறது',
                                        ),
                                      ),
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
                      onPressed:
                          _busy ? null : () => _editName(profile.displayName),
                      icon: const Icon(Icons.edit_outlined),
                      label: const LocalizedUiText('Edit profile'),
                    ),
                    OutlinedButton.icon(
                      key: const ValueKey('profile-upload'),
                      onPressed: _busy ? null : _uploadImage,
                      icon: const Icon(Icons.photo_camera_outlined),
                      label: const LocalizedUiText('Upload image'),
                    ),
                    if (profile.avatarUrl != null)
                      TextButton(
                        key: const ValueKey('profile-remove-image'),
                        onPressed: _busy ? null : _removeImage,
                        child: const LocalizedUiText('Remove image'),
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
        error:
            (error, _) =>
                Text(localizedProfileError(context, authErrorMessage(error))),
        loading:
            () => LinearProgressIndicator(
              semanticsLabel: uiText(
                context,
                'Loading account profile',
                'கணக்கு சுயவிவரம் ஏற்றப்படுகிறது',
              ),
            ),
      ),
    ];
  }
}
