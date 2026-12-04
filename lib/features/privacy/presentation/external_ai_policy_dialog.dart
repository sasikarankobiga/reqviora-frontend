import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/auth_session.dart';
import '../../../core/network/api_client.dart';
import '../../../l10n/language_settings.dart';
import '../../projects/application/projects_providers.dart';
import '../data/external_ai_policy_repository.dart';

/// Explicit policy decision; never automatically resubmits an AI request.
class ExternalAiPolicyButton extends ConsumerWidget {
  const ExternalAiPolicyButton({super.key, this.disabled = false});
  final bool disabled;
  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton.icon(
    onPressed: disabled || !authSession.authenticated
        ? null
        : () {
            showDialog<void>(
              context: context,
              builder: (_) => ExternalAiPolicyDialog(
                repository: ExternalAiPolicyRepository(
                  ref.read(apiClientProvider),
                ),
              ),
            );
          },
    icon: const Icon(Icons.policy_outlined),
    label: Text(
      uiText(
        context,
        'Review external AI policy',
        'வெளிப்புற AI கொள்கையைப் பார்க்கவும்',
      ),
    ),
  );
}

class ExternalAiPolicyDialog extends StatefulWidget {
  const ExternalAiPolicyDialog({super.key, required this.repository});
  final ExternalAiPolicyRepository repository;
  @override
  State<ExternalAiPolicyDialog> createState() => _ExternalAiPolicyDialogState();
}

class _ExternalAiPolicyDialogState extends State<ExternalAiPolicyDialog> {
  ExternalAiPolicy? policy;
  bool busy = true;
  bool reviewed = false;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      busy = true;
      reviewed = false;
      policy = null;
      error = null;
    });
    try {
      final result = await widget.repository.load();
      if (mounted) setState(() => policy = result);
    } catch (_) {
      if (mounted) {
        setState(
          () => error =
              'Policy unavailable. Reload to review the current version.',
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> decide(bool accepted) async {
    final current = policy;
    if (busy || current == null || (accepted && !reviewed)) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final updated = await widget.repository.decide(current, accepted);
      if (mounted) {
        setState(() {
          policy = updated;
          reviewed = false;
        });
      }
    } on ApiException catch (failure) {
      if (mounted) {
        setState(() {
          policy = null;
          reviewed = false;
          error = failure.statusCode == 409
              ? 'The policy changed. Reload and review the new version.'
              : 'Decision not confirmed. Reload to verify the current status.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          policy = null;
          reviewed = false;
          error =
              'Decision not confirmed. Reload to verify the current status.';
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = policy;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(
          uiText(context, 'External AI policy', 'வெளிப்புற AI கொள்கை'),
        ),
        content: SizedBox(
          width: 560,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (busy) const LinearProgressIndicator(),
                if (error != null) Text(error!),
                if (!busy && current == null && error == null)
                  const Text(
                    'No approved external AI policy is published. AI requests remain unavailable.',
                  ),
                if (current != null) ...[
                  Text('Version: ${current.version}'),
                  Text(
                    current.accepted
                        ? 'Status: Accepted'
                        : 'Status: Not accepted',
                  ),
                  const Divider(),
                  SelectableText(current.text),
                  const Divider(),
                  if (!current.accepted)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'I have reviewed and accept this policy version.',
                      ),
                      value: reviewed,
                      onChanged: busy
                          ? null
                          : (v) => setState(() => reviewed = v ?? false),
                    ),
                  if (current.accepted)
                    const Text(
                      'Withdraw consent to stop future AI processing. Requests already sent cannot be recalled.',
                    ),
                ],
                const SizedBox(height: 8),
                const Text(
                  'After reviewing the policy, close this dialog and explicitly retry your AI request.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : load,
            child: const Text('Reload'),
          ),
          if (current?.accepted == true)
            OutlinedButton(
              onPressed: busy ? null : () => decide(false),
              child: const Text('Withdraw consent'),
            ),
          if (current != null && !current.accepted)
            FilledButton(
              onPressed: busy || !reviewed ? null : () => decide(true),
              child: const Text('Accept policy'),
            ),
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
