import '../../../core/network/api_client.dart';

class LoginChallenge {
  const LoginChallenge({
    required this.id,
    required this.expiresAt,
    required this.resendAvailableAt,
    required this.attemptsRemaining,
  });

  final String id;
  final DateTime expiresAt;
  final DateTime resendAvailableAt;
  final int attemptsRemaining;

  factory LoginChallenge.fromJson(Object? value) {
    if (value is! Map) {
      throw const ApiException(502, 'Invalid login challenge response.');
    }
    final code = value['code'];
    final id = value['challengeId'];
    final expiresAt = DateTime.tryParse(value['expiresAt']?.toString() ?? '');
    final resendAt = DateTime.tryParse(
      value['resendAvailableAt']?.toString() ?? '',
    );
    final attempts = value['attemptsRemaining'];
    final now = DateTime.now().toUtc();
    if (code != 'email_otp_required' ||
        id is! String ||
        !RegExp(
          r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
        ).hasMatch(id) ||
        expiresAt == null ||
        resendAt == null ||
        !expiresAt.toUtc().isAfter(now) ||
        resendAt.toUtc().isAfter(expiresAt.toUtc()) ||
        attempts is! int ||
        attempts < 1 ||
        attempts > 5) {
      throw const ApiException(502, 'Invalid login challenge response.');
    }
    return LoginChallenge(
      id: id,
      expiresAt: expiresAt.toUtc(),
      resendAvailableAt: resendAt.toUtc(),
      attemptsRemaining: attempts,
    );
  }
}
