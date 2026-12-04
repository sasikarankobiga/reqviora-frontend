import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';

const externalAiConsentMessage =
    'Review and accept the current external AI policy, then retry the request.';

bool isExternalAiConsentError(Object error) {
  if (error is! ApiException || error.statusCode != 403) return false;
  final message = error.message.toLowerCase();
  return message.startsWith(
        'current external ai policy acceptance is required.',
      ) ||
      message.startsWith('external_processing_consent_required') ||
      message.startsWith('stitch_consent_required');
}

class ExternalAiPolicy {
  const ExternalAiPolicy(this.version, this.text, this.sha256, this.accepted);
  final String version, text, sha256;
  final bool accepted;
}

class ExternalAiPolicyRepository {
  ExternalAiPolicyRepository(this.api) : generation = authSession.generation;
  final ApiClient api;
  final int generation;

  void ensureSession() {
    if (!authSession.authenticated || authSession.generation != generation) {
      throw const ApiException(401, 'The account session changed.');
    }
  }

  Map? externalPolicy(Object? raw) {
    if (raw is! List) throw const FormatException('Invalid policy response.');
    final matches = raw
        .where((row) => row is Map && row['key'] == 'external-ai')
        .toList();
    if (matches.length > 1) throw const FormatException('Duplicate AI policy.');
    return matches.isEmpty ? null : matches.single as Map;
  }

  Future<ExternalAiPolicy?> load() async {
    ensureSession();
    final doc = externalPolicy(await api.get('/api/policies'));
    ensureSession();
    if (doc == null) return null;
    final version = doc['version'], text = doc['text'], digest = doc['sha256'];
    if (version is! String ||
        version.trim().isEmpty ||
        version.length > 64 ||
        text is! String ||
        text.trim().isEmpty ||
        text.length > 100000 ||
        digest is! String ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(digest)) {
      throw const FormatException('Invalid external AI policy.');
    }
    final status = externalPolicy(await api.get('/api/policies/me'));
    ensureSession();
    if (status == null ||
        status['version'] != version ||
        status['sha256'] != digest ||
        status['accepted'] is! bool) {
      throw const FormatException('Policy changed. Reload the current policy.');
    }
    return ExternalAiPolicy(version, text, digest, status['accepted'] as bool);
  }

  Future<ExternalAiPolicy> decide(
    ExternalAiPolicy policy,
    bool accepted,
  ) async {
    ensureSession();
    final result = await api.post('/api/policies/me', {
      'key': 'external-ai',
      'version': policy.version,
      'sha256': policy.sha256,
      'accepted': accepted,
    });
    ensureSession();
    if (result is! Map ||
        result['key'] != 'external-ai' ||
        result['version'] != policy.version ||
        result['sha256'] != policy.sha256 ||
        result['accepted'] != accepted) {
      throw const FormatException('Policy decision was not confirmed.');
    }
    final current = await load();
    if (current == null ||
        current.version != policy.version ||
        current.sha256 != policy.sha256 ||
        current.accepted != accepted) {
      throw const FormatException('Policy changed. Reload the current policy.');
    }
    return current;
  }
}
