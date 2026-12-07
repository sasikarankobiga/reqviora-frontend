import '../../../core/network/api_client.dart';

const policyKeys = {'terms', 'privacy', 'external-ai'};

typedef ServerPolicy =
    ({String key, String version, String digest, String text});
typedef PolicyDecision =
    ({
      String key,
      String version,
      String digest,
      bool accepted,
      DateTime? decidedAt,
    });

class PolicyCenterRepository {
  const PolicyCenterRepository(this.api);
  final ApiClient api;

  Future<List<ServerPolicy>> published() async => _rows(
        await api.get('/api/policies'),
      )
      .map((row) {
        final (key, version, digest) = _identity(row);
        final text = row['text'];
        if (text is! String || text.trim().isEmpty || text.length > 100000) {
          throw const FormatException('Invalid policy text.');
        }
        return (key: key, version: version, digest: digest, text: text);
      })
      .toList(growable: false);

  Future<List<PolicyDecision>> current() async =>
      _rows(await api.get('/api/policies/me')).map(_decision).toList();

  Future<List<PolicyDecision>> history(int offset, int limit) async => _rows(
    await api.get('/api/policies/me/history?offset=$offset&limit=$limit'),
  ).map(_decision).toList(growable: false);

  Future<PolicyDecision> decide(ServerPolicy policy, bool accepted) async {
    if (!accepted && policy.key != 'external-ai') {
      throw ArgumentError('Only external AI consent can be withdrawn here.');
    }
    final response = await api.post('/api/policies/me', {
      'key': policy.key,
      'version': policy.version,
      'sha256': policy.digest,
      'accepted': accepted,
    });
    if (response is! Map<String, dynamic>) {
      throw const FormatException('Invalid policy decision response.');
    }
    final receipt = _decision(response);
    if (!matches(policy, receipt) ||
        receipt.accepted != accepted ||
        receipt.decidedAt == null) {
      throw const FormatException('Policy decision could not be confirmed.');
    }
    return receipt;
  }

  static bool matches(ServerPolicy policy, PolicyDecision receipt) =>
      policy.key == receipt.key &&
      policy.version == receipt.version &&
      policy.digest == receipt.digest;

  static (String, String, String) _identity(Map<String, dynamic> row) {
    final key = row['key'], version = row['version'], digest = row['sha256'];
    if (key is! String ||
        !policyKeys.contains(key) ||
        version is! String ||
        version.trim().isEmpty ||
        version.length > 64 ||
        digest is! String ||
        !RegExp(r'^[a-fA-F0-9]{64}$').hasMatch(digest)) {
      throw const FormatException('Invalid policy identity.');
    }
    return (key, version, digest.toLowerCase());
  }

  static PolicyDecision _decision(Map<String, dynamic> row) {
    final (key, version, digest) = _identity(row);
    final accepted = row['accepted'], timestamp = row['decidedAt'];
    final date = timestamp is String ? DateTime.tryParse(timestamp) : null;
    if (accepted is! bool || (timestamp != null && date == null)) {
      throw const FormatException('Invalid policy decision.');
    }
    return (
      key: key,
      version: version,
      digest: digest,
      accepted: accepted,
      decidedAt: date,
    );
  }

  static List<Map<String, dynamic>> _rows(Object? value) {
    if (value is! List || value.any((row) => row is! Map<String, dynamic>)) {
      throw const FormatException('Invalid policy list.');
    }
    return value.cast<Map<String, dynamic>>();
  }
}
