import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../l10n/language_settings.dart';
import '../../data/repositories/admin_mfa_repository.dart';
import 'admin_mfa_recovery_page.dart';

/// Displayed after the server accepts the current session's overview MFA.
class AdminMfaRecoveryAction extends StatelessWidget {
  const AdminMfaRecoveryAction({super.key, required this.api});

  final ApiClient api;

  @override
  Widget build(BuildContext context) => Align(
    alignment: AlignmentDirectional.centerStart,
    child: OutlinedButton.icon(
      key: const ValueKey('admin-open-mfa-recovery'),
      onPressed:
          () => Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder:
                  (_) => AdminMfaRecoveryPage(
                    repository: AdminMfaRepository(api),
                    canRequestRecovery: true,
                  ),
            ),
          ),
      icon: const Icon(Icons.security),
      label: Text(
        uiText(context, 'Administrator MFA recovery', 'நிர்வாகி MFA மீட்பு'),
      ),
    ),
  );
}
