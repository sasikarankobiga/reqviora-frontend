part of 'admin_mfa_enrollment_page.dart';

extension _EnrollmentFields on _AdminMfaEnrollmentPageState {
  Widget _field({
    required String id,
    required String label,
    required TextEditingController controller,
    bool secret = false,
    TextInputType? keyboardType,
    FocusNode? focusNode,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        key: ValueKey(id),
        controller: controller,
        focusNode: focusNode,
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
      Text(
        uiText(
          context,
          'Request administrator MFA enrollment',
          'நிர்வாகி MFA பதிவைக் கோரவும்',
        ),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      _field(
        id: 'admin-enrollment-email',
        label: uiText(context, 'Administrator email', 'நிர்வாகி மின்னஞ்சல்'),
        controller: _email,
        keyboardType: TextInputType.emailAddress,
      ),
      _field(
        id: 'admin-enrollment-password',
        label: uiText(context, 'Password', 'கடவுச்சொல்'),
        controller: _password,
        secret: true,
      ),
      FilledButton(
        key: const ValueKey('admin-bootstrap-request'),
        onPressed: _busy ? null : _requestBootstrap,
        child: Text(uiText(context, 'Request enrollment', 'பதிவைக் கோரவும்')),
      ),
      const SizedBox(height: 24),
      const Divider(),
      const SizedBox(height: 12),
      Text(
        uiText(
          context,
          'Already received an enrollment credential?',
          'பதிவு சான்று ஏற்கெனவே கிடைத்ததா?',
        ),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      const SizedBox(height: 12),
      _field(
        id: 'admin-enrollment-token',
        label: uiText(context, 'Enrollment credential', 'பதிவு சான்று'),
        controller: _token,
        secret: true,
      ),
      Text(
        uiText(
          context,
          'Enrollment credentials expire after 10 minutes and provision once. After a reload or expired setup, request a fresh credential and scan the new QR code.',
          'பதிவு சான்றுகள் 10 நிமிடங்களில் காலாவதியாகி ஒருமுறை மட்டுமே அமைக்கப்படும். மீளேற்றம் அல்லது காலாவதிக்குப் பிறகு புதிய சான்றைக் கோரி புதிய QR குறியீட்டை ஸ்கேன் செய்யவும்.',
        ),
      ),
      FilledButton(
        key: const ValueKey('admin-provision-request'),
        onPressed: _busy ? null : _requestProvision,
        child: Text(
          uiText(
            context,
            'Set up authenticator',
            'அங்கீகாரச் செயலியை அமைக்கவும்',
          ),
        ),
      ),
    ];
  }

  List<Widget> _provisionContent(AdminMfaProvision provision) {
    return [
      Text(
        uiText(
          context,
          'Scan this private QR code with your authenticator app, or enter the setup key manually.',
          'இந்தத் தனிப்பட்ட QR குறியீட்டை அங்கீகாரச் செயலியில் ஸ்கேன் செய்யவும் அல்லது அமைப்புச் சாவியை உள்ளிடவும்.',
        ),
      ),
      const SizedBox(height: 12),
      Center(child: AdminMfaQr(provision: provision)),
      if (provision.expiresAt != null)
        Text(
          '${uiText(context, 'Setup expires (UTC)', 'அமைப்பு காலாவதி (UTC)')}: ${provision.expiresAt!.toIso8601String()}',
          key: const ValueKey('admin-enrollment-expiry'),
        ),
      const SizedBox(height: 8),
      Text(
        uiText(
          context,
          'Account: REQVIORA administrator',
          'கணக்கு: REQVIORA நிர்வாகி',
        ),
      ),
      if (provision.setupReference case final reference?)
        Text(
          uiText(
            context,
            'Use the authenticator entry ending in [$reference].',
            '[$reference] என்று முடியும் அங்கீகாரப் பதிவைப் பயன்படுத்தவும்.',
          ),
        ),
      const SizedBox(height: 12),
      Text(
        uiText(
          context,
          'Private authenticator setup key',
          'தனிப்பட்ட அங்கீகார அமைப்புச் சாவி',
        ),
      ),
      SelectableText(
        provision.secret,
        key: const ValueKey('admin-enrollment-secret'),
      ),
      const SizedBox(height: 20),
      Text(
        uiText(
          context,
          'Recovery codes — store securely offline.',
          'மீட்புக் குறியீடுகள் — இணையத்திற்கு வெளியே பாதுகாப்பாகச் சேமிக்கவும்.',
        ),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      Text(
        uiText(
          context,
          'Never share these codes or your setup key.',
          'இந்தக் குறியீடுகளையோ அமைப்புச் சாவியையோ பகிர வேண்டாம்.',
        ),
      ),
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
        title: Text(
          uiText(
            context,
            'I have securely saved my recovery codes.',
            'மீட்புக் குறியீடுகளைப் பாதுகாப்பாகச் சேமித்துள்ளேன்.',
          ),
        ),
      ),
      _field(
        id: 'admin-enrollment-code',
        label: uiText(
          context,
          'Six-digit authenticator code',
          'ஆறு இலக்க அங்கீகாரக் குறியீடு',
        ),
        controller: _code,
        focusNode: _codeFocus,
        keyboardType: TextInputType.number,
        secret: true,
      ),
      FilledButton(
        key: const ValueKey('admin-enrollment-verify'),
        onPressed: _busy || !_savedCodes ? null : _verify,
        child: Text(
          uiText(
            context,
            'Verify administrator MFA',
            'நிர்வாகி MFA சரிபார்க்கவும்',
          ),
        ),
      ),
    ];
  }
}
