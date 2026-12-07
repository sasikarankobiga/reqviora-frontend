import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/language_settings.dart';
import '../../projects/application/projects_providers.dart';
import '../data/policy_center_repository.dart';
import 'policy_decision_history.dart';

final _policyRepository = Provider(
  (ref) => PolicyCenterRepository(ref.watch(apiClientProvider)),
);
final _published = FutureProvider.autoDispose(
  (ref) => ref.watch(_policyRepository).published(),
  retry: (_, _) => null,
);
final _current = FutureProvider.autoDispose(
  (ref) => ref.watch(_policyRepository).current(),
  retry: (_, _) => null,
);

class ConnectedPolicyPage extends ConsumerStatefulWidget {
  const ConnectedPolicyPage({super.key, this.policyId});
  final String? policyId;

  @override
  ConsumerState<ConnectedPolicyPage> createState() => _ConnectedPolicyState();
}

class _ConnectedPolicyState extends ConsumerState<ConnectedPolicyPage> {
  bool _saving = false;
  String? _notice;

  String _t(String en, String ta) => uiText(context, en, ta);

  Future<void> _decide(ServerPolicy policy, bool accepted) async {
    if (_saving || !authSession.authenticated) return;
    final generation = authSession.generation;
    setState(() {
      _saving = true;
      _notice = null;
    });
    try {
      await ref.read(_policyRepository).decide(policy, accepted);
      if (!mounted || generation != authSession.generation) return;
      ref.invalidate(_current);
      setState(
        () => _notice = _t('Decision saved.', 'முடிவு சேமிக்கப்பட்டது.'),
      );
    } catch (error) {
      if (!mounted || generation != authSession.generation) return;
      ref.invalidate(_current);
      if (error is ApiException && error.statusCode == 409) {
        ref.invalidate(_published);
        setState(
          () =>
              _notice = _t(
                'The policy version changed. Review the current version.',
                'கொள்கைப் பதிப்பு மாறியுள்ளது. தற்போதைய பதிப்பைப் படிக்கவும்.',
              ),
        );
      } else {
        setState(
          () =>
              _notice = _t(
                'The decision could not be confirmed. Check the current status.',
                'முடிவை உறுதிப்படுத்த முடியவில்லை. தற்போதைய நிலையைச் சரிபார்க்கவும்.',
              ),
        );
      }
    } finally {
      if (mounted && generation == authSession.generation) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = _t('Privacy and policies', 'தனியுரிமையும் கொள்கைகளும்');
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [LanguageSwitcher()]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ref
              .watch(_published)
              .when(
                skipLoadingOnRefresh: false,
                loading: () => const Center(child: CircularProgressIndicator()),
                error:
                    (_, _) => Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _t(
                              'Policies could not be loaded.',
                              'கொள்கைகளை ஏற்ற முடியவில்லை.',
                            ),
                          ),
                          TextButton(
                            onPressed: () => ref.invalidate(_published),
                            child: Text(_t('Retry', 'மீண்டும் முயலவும்')),
                          ),
                        ],
                      ),
                    ),
                data: (documents) => _contents(documents, title),
              ),
        ),
      ),
    );
  }

  Widget _contents(List<ServerPolicy> documents, String title) {
    final document =
        documents.where((p) => p.key == widget.policyId).firstOrNull;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        if (widget.policyId == null) ...[
          if (documents.isEmpty)
            Text(
              _t(
                'No policies have been published yet.',
                'கொள்கைகள் இன்னும் வெளியிடப்படவில்லை.',
              ),
            ),
          for (final policy in documents)
            ListTile(
              title: Text(policyTitle(context, policy.key)),
              subtitle: Text(policy.version),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/policies/${policy.key}'),
            ),
          if (authSession.authenticated)
            OutlinedButton(
              onPressed: () {
                final repo = ref.read(_policyRepository);
                showDialog<void>(
                  context: context,
                  builder: (_) => PolicyDecisionHistory(repository: repo),
                );
              },
              child: Text(
                _t('View decision history', 'முடிவு வரலாற்றைப் பார்க்கவும்'),
              ),
            ),
          TextButton(
            onPressed:
                () => context.go(
                  authSession.authenticated ? '/privacy' : '/projects',
                ),
            child: Text(_t('Return to REQVIORA', 'REQVIORA-க்குத் திரும்புக')),
          ),
        ] else ...[
          TextButton(
            onPressed: () => context.go('/policies'),
            child: Text(title),
          ),
          if (document == null)
            Text(
              _t('This policy is unavailable.', 'இந்தக் கொள்கை கிடைக்கவில்லை.'),
            )
          else ...[
            Text(
              policyTitle(context, document.key),
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            Text('${_t('Version', 'பதிப்பு')} ${document.version}'),
            SelectableText('SHA-256 ${document.digest}'),
            const SizedBox(height: 16),
            SelectableText(document.text),
            if (authSession.authenticated) _actions(document),
          ],
        ],
      ],
    );
  }

  Widget _actions(ServerPolicy policy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Divider(height: 32),
        if (_notice != null) Semantics(liveRegion: true, child: Text(_notice!)),
        ref
            .watch(_current)
            .when(
              skipLoadingOnRefresh: false,
              loading: () => const LinearProgressIndicator(),
              error:
                  (_, _) => TextButton(
                    onPressed: () => ref.invalidate(_current),
                    child: Text(
                      _t(
                        'Reload decision status',
                        'முடிவு நிலையை மீண்டும் ஏற்றவும்',
                      ),
                    ),
                  ),
              data: (decisions) {
                final current =
                    decisions
                        .where((d) => PolicyCenterRepository.matches(policy, d))
                        .firstOrNull;
                if (current == null) {
                  return TextButton(
                    onPressed: () {
                      ref.invalidate(_published);
                      ref.invalidate(_current);
                    },
                    child: Text(
                      _t(
                        'Reload current policy',
                        'தற்போதைய கொள்கையை மீண்டும் ஏற்றவும்',
                      ),
                    ),
                  );
                }
                if (current.accepted && policy.key != 'external-ai') {
                  return Text(
                    _t(
                      'This version is accepted.',
                      'இந்தப் பதிப்பு ஏற்கப்பட்டுள்ளது.',
                    ),
                  );
                }
                return FilledButton(
                  onPressed:
                      _saving ? null : () => _decide(policy, !current.accepted),
                  child: Text(
                    current.accepted
                        ? _t(
                          'Withdraw external AI consent',
                          'வெளிப்புற AI ஒப்புதலைத் திரும்பப் பெறவும்',
                        )
                        : _t('Accept this version', 'இந்தப் பதிப்பை ஏற்கவும்'),
                  ),
                );
              },
            ),
      ],
    );
  }
}
