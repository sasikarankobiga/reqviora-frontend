import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import '../demo/demo_storage.dart';
import '../auth/auth_session.dart';

/// Account experience for the standalone, on-device-only Flutter frontend.
/// Browser storage is NOT a trusted authentication authority. Production
/// identity, password reset and authorization require a real backend.
class FrontendIdentity extends ChangeNotifier {
  static const _accountKey = 'frontend-v9:accounts';
  static const _sessionKey = 'frontend-v9:active-email';
  String? _email;
  String? _pendingCode;
  String? _pendingEmail;
  String? _resetCode;
  String? _resetEmail;

  FrontendIdentity() {
    final persisted = demoRead(_sessionKey);
    if (persisted != null && _find(persisted)?['verified'] == true) {
      _email = persisted;
    }
  }

  bool get signedIn => _email != null;
  String? get email => _email;
  String get displayName => (_find(_email ?? '')?['name'] as String?) ?? 'Workspace';
  String get initials {
    final words = displayName.trim().split(RegExp(r'\s+'));
    if (words.isEmpty || words.first.isEmpty) return 'R';
    return words.take(2).map((w) => w[0].toUpperCase()).join();
  }
  String get storageScope => sha256.convert(utf8.encode(_email ?? 'signed-out')).toString().substring(0, 16);
  String? get pendingCode => _pendingCode;
  String? get pendingEmail => _pendingEmail;
  String? get resetCode => _resetCode;
  String? get resetEmail => _resetEmail;

  List<Map<String, dynamic>> _accounts() {
    try {
      final data = jsonDecode(demoRead(_accountKey) ?? '[]');
      if (data is List) {
        return data.whereType<Map>().map((v) => Map<String, dynamic>.from(v)).toList();
      }
    } catch (_) { /* Treat corrupt browser data as unavailable. */ }
    return [];
  }
  Map<String, dynamic>? _find(String value) {
    final needle = value.trim().toLowerCase();
    for (final a in _accounts()) {
      if (a['email'] == needle) return a;
    }
    return null;
  }
  void _saveAccounts(List<Map<String, dynamic>> entries) =>
      demoWrite(_accountKey, jsonEncode(entries));
  String _code() => (100000 + Random.secure().nextInt(900000)).toString();
  String _salt() => List<int>.generate(24, (_) => Random.secure().nextInt(256))
      .map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  String _digest(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  String? register(String name, String email, String password) {
    final e = email.trim().toLowerCase();
    if (name.trim().length < 2) return 'Enter your full name.';
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(e)) return 'Enter a valid email.';
    if (password.length < 8) return 'Use a password with at least eight characters.';
    final all = _accounts();
    if (_find(e) != null) return 'An account with this email already exists on this browser.';
    final salt = _salt();
    all.add({'name': name.trim(), 'email': e, 'salt': salt,
      'passwordHash': _digest(salt, password), 'verified': false});
    _saveAccounts(all);
    _pendingEmail = e;
    _pendingCode = _code();
    notifyListeners();
    return null;
  }
  void resendLocalCode(String email) {
    final value = email.trim().toLowerCase();
    if (_find(value) == null) return;
    _pendingEmail = value;
    _pendingCode = _code();
    notifyListeners();
  }
  bool verify(String email, String code) {
    if (_pendingEmail != email.trim().toLowerCase() || _pendingCode != code.trim()) return false;
    final all = _accounts();
    final index = all.indexWhere((a) => a['email'] == _pendingEmail);
    if (index < 0) return false;
    all[index]['verified'] = true;
    _saveAccounts(all);
    _pendingCode = null;
    _pendingEmail = null;
    notifyListeners();
    return true;
  }
  String? signIn(String email, String password) {
    final e = email.trim().toLowerCase();
    final a = _find(e);
    if (a == null || a['passwordHash'] != _digest('${a['salt']}', password)) {
      return 'Incorrect email or password.';
    }
    if (a['verified'] != true) {
      resendLocalCode(e);
      return 'Verify your email in this browser first.';
    }
    _email = e;
    demoWrite(_sessionKey, e);
    authSession.signIn('frontend-only:$storageScope');
    notifyListeners();
    return null;
  }
  bool beginReset(String email) {
    final e = email.trim().toLowerCase();
    if (_find(e) == null) return false;
    _resetEmail = e;
    _resetCode = _code();
    notifyListeners();
    return true;
  }
  bool resetPassword(String email, String code, String password) {
    if (password.length < 8 || _resetEmail != email.trim().toLowerCase() ||
        _resetCode != code.trim()) {
      return false;
    }
    final all = _accounts();
    final i = all.indexWhere((a) => a['email'] == _resetEmail);
    if (i < 0) return false;
    final salt = _salt();
    all[i]['salt'] = salt;
    all[i]['passwordHash'] = _digest(salt, password);
    _saveAccounts(all);
    _resetCode = null; _resetEmail = null;
    notifyListeners();
    return true;
  }
  bool updateName(String name) {
    if (_email == null || name.trim().length < 2) return false;
    final all = _accounts();
    final i = all.indexWhere((a) => a['email'] == _email);
    if (i < 0) return false;
    all[i]['name'] = name.trim();
    _saveAccounts(all);
    notifyListeners();
    return true;
  }
  void signOut() {
    _email = null;
    demoRemove(_sessionKey);
    authSession.signOut();
    notifyListeners();
  }
}

final frontendIdentity = FrontendIdentity();
