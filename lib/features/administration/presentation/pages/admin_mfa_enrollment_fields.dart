part of 'admin_mfa_enrollment_page.dart';

extension _EnrollmentFields on _AdminMfaEnrollmentPageState {
  Widget _field({
    required String id,
    required String label,
    required TextEditingController controller,
    bool secret = false,
    TextInputType? keyboardType,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: ValueKey(id),
        controller: controller,
        enabled: !_busy,
        obscureText: secret,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }

  List<Widget> _initialContent() {
    return [
      const Text(
        'Request administrator MFA enrollment',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      _field(
        id: 'admin-enrollment-email',
        label: 'Administrator email',
        controller: _email,
        keyboardType: TextInputType.emailAddress,
      ),
      _field(
        id: 'admin-enrollment-password',
        label: 'Password',
        controller: _password,
        secret: true,
      ),
      FilledButton(
        key: const ValueKey('admin-bootstrap-request'),
        onPressed: _busy ? null : _requestBootstrap,
        child: const Text('Request enrollment'),
      ),
      const SizedBox(height: 24),
      const Divider(),
      const SizedBox(height: 12),
      const Text(
        'Already received an enrollment credential?',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      _field(
        id: 'admin-enrollment-token',
        label: 'Enrollment credential',
        controller: _token,
        secret: true,
      ),
      FilledButton(
        key: const ValueKey('admin-provision-request'),
        onPressed: _busy ? null : _requestProvision,
        child: const Text('Set up authenticator'),
      ),
    ];
  }

  List<Widget> _provisionContent(AdminMfaProvision provision) {
    return [
      const Text('Add the setup key to your authenticator app.'),
      const SizedBox(height: 8),
      const Text('Account: REQVIORA administrator'),
      const SizedBox(height: 12),
      const Text('Private authenticator setup key'),
      SelectableText(
        provision.secret,
        key: const ValueKey('admin-enrollment-secret'),
      ),
      const SizedBox(height: 20),
      const Text(
        'Recovery codes — store securely offline.',
        style: TextStyle(fontWeight: FontWeight.bold),
      ),
      const Text('Never share these codes or your setup key.'),
      const SizedBox(height: 8),
      SelectableText(
        provision.recoveryCodes.join('\n'),
        key: const ValueKey('admin-enrollment-recovery-codes'),
      ),
      CheckboxListTile(
        key: const ValueKey('admin-recovery-confirmation'),
        contentPadding: EdgeInsets.zero,
        value: _savedCodes,
        onChanged:
            _busy
                ? null
                : (value) {
                  if (!_guard()) return;
                  _confirmSavedCodes(value);
                },
        title: const Text('I have securely saved my recovery codes.'),
      ),
      _field(
        id: 'admin-enrollment-code',
        label: 'Six-digit authenticator code',
        controller: _code,
        keyboardType: TextInputType.number,
        secret: true,
      ),
      FilledButton(
        key: const ValueKey('admin-enrollment-verify'),
        onPressed: _busy || !_savedCodes ? null : _verify,
        child: const Text('Verify administrator MFA'),
      ),
    ];
  }

}
