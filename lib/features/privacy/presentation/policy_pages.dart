import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../l10n/language_settings.dart';
import 'connected_policy_page.dart';

class PublishedPolicy {
  const PublishedPolicy({
    required this.id,
    required this.title,
    required this.version,
    required this.effectiveDate,
    required this.body,
  });

  final String id;
  final String title;
  final String version;
  final String effectiveDate;
  final String body;
}

// Add only reviewed public wording with its approved version and effective date.
const publishedPolicies = <PublishedPolicy>[];

class PolicyCenterLink extends StatelessWidget {
  const PolicyCenterLink({super.key});

  @override
  Widget build(BuildContext context) {
    final router = GoRouter.maybeOf(context);
    return TextButton(
      onPressed: router == null ? null : () => router.push('/policies'),
      child: Text(
        uiText(context, 'Privacy and policies', 'தனியுரிமையும் கொள்கைகளும்'),
      ),
    );
  }
}

class PolicyCenterPage extends StatelessWidget {
  const PolicyCenterPage({super.key, this.policyId, this.policies});

  final String? policyId;
  final List<PublishedPolicy>? policies;

  @override
  Widget build(BuildContext context) {
    if (this.policies == null && !isLocalDemo) {
      return ConnectedPolicyPage(key: ValueKey(policyId), policyId: policyId);
    }
    final policies = this.policies ?? publishedPolicies;
    final policy = policies.where((item) => item.id == policyId).firstOrNull;
    final title = uiText(
      context,
      'Privacy and policies',
      'தனியுரிமையும் கொள்கைகளும்',
    );
    return Scaffold(
      appBar: AppBar(title: Text(title), actions: const [LanguageSwitcher()]),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              if (policy != null) ...[
                Semantics(
                  header: true,
                  child: Text(
                    policy.title,
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  '${uiText(context, 'Version', 'பதிப்பு')} ${policy.version}',
                ),
                Text(
                  '${uiText(context, 'Effective date', 'நடைமுறைத் தேதி')} ${policy.effectiveDate}',
                ),
                const SizedBox(height: 16),
                SelectableText(policy.body),
              ] else if (policyId != null) ...[
                Text(
                  uiText(
                    context,
                    'This policy is unavailable.',
                    'இந்தக் கொள்கை கிடைக்கவில்லை.',
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/policies'),
                  child: Text(title),
                ),
              ] else if (policies.isEmpty)
                Text(
                  uiText(
                    context,
                    'No policies have been published yet.',
                    'கொள்கைகள் இன்னும் வெளியிடப்படவில்லை.',
                  ),
                )
              else
                for (final document in policies)
                  ListTile(
                    title: Text(document.title),
                    trailing: const Icon(Icons.chevron_right),
                    onTap:
                        () => context.push(
                          '/policies/${Uri.encodeComponent(document.id)}',
                        ),
                  ),
              if (!Navigator.of(context).canPop() && policyId == null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => context.go('/projects'),
                    child: Text(
                      uiText(
                        context,
                        'Return to REQVIORA',
                        'REQVIORA-க்குத் திரும்புக',
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
