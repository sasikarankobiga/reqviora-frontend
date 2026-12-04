import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_session.dart';
import '../../../core/auth/auth_session_provider.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../projects/application/projects_providers.dart';

typedef ProjectQuota = ({int count, int limit, int remaining, bool enabled});
typedef ProjectAccess = ({bool free, bool paid, bool pending, bool paymentRequired, bool enabled});

class ProjectQuotaRepository {
  const ProjectQuotaRepository(this.api);
  final ApiClient api;
  Future<ProjectQuota> quota() async {
    final generation = authSession.generation;
    final raw = await api.get('/api/billing/quota');
    if (authSession.generation != generation) {
      throw StateError('Session changed.');
    }
    if (raw is! Map || raw['projectCount'] is! int || raw['freeProjectLimit'] is! int ||
        raw['freeProjectsRemaining'] is! int || raw['enforcementEnabled'] is! bool) {
      throw const FormatException('Invalid quota response.');
    }
    final count = raw['projectCount'] as int, limit = raw['freeProjectLimit'] as int,
      remaining = raw['freeProjectsRemaining'] as int;
    if (count < 0 || limit < 0 || remaining < 0 || remaining > limit) {
      throw const FormatException('Invalid quota counts.');
    }
    return (count: count, limit: limit, remaining: remaining, enabled: raw['enforcementEnabled'] as bool);
  }

  Future<ProjectAccess> access(String projectId) async {
    final generation = authSession.generation;
    final raw = await api.get('/api/projects/${Uri.encodeComponent(projectId)}/billing/access');
    if (authSession.generation != generation) {
      throw StateError('Session changed.');
    }
    if (raw is! Map || raw['projectId'] != projectId ||
        ['free','paid','pending','paymentRequired','enforcementEnabled'].any((key) => raw[key] is! bool)) {
      throw const FormatException('Invalid project access response.');
    }
    return (free: raw['free'] as bool, paid: raw['paid'] as bool,
      pending: raw['pending'] as bool, paymentRequired: raw['paymentRequired'] as bool,
      enabled: raw['enforcementEnabled'] as bool);
  }
}

final projectQuotaProvider = FutureProvider.autoDispose<ProjectQuota?>((ref) async {
  ref.watch(authSessionGenerationProvider);
  ref.watch(projectsProvider);
  if (isLocalDemo || !authSession.authenticated) return null;
  return ProjectQuotaRepository(ref.watch(apiClientProvider)).quota();
});

final projectAccessProvider = FutureProvider.autoDispose.family<ProjectAccess?, String>((ref, id) async {
  ref.watch(authSessionGenerationProvider);
  if (isLocalDemo || !authSession.authenticated) return null;
  return ProjectQuotaRepository(ref.watch(apiClientProvider)).access(id);
});

String projectAccessLabel(ProjectAccess value) {
  if (!value.enabled) return 'Quota enforcement off';
  if (value.free) return 'Free project';
  if (value.paid) return 'Paid';
  if (value.pending) return 'Payment pending';
  if (value.paymentRequired) return 'Payment required';
  return 'Access status unavailable';
}
