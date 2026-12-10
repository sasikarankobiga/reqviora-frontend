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
    onPressed:
        disabled || !authSession.authenticated
            ? null
            : () {
              showDialog<void>(
                context: context,
                builder:
                    (_) => ExternalAiPolicyDialog(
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

enum _PolicyFailure { unavailable, changed, unconfirmed }

class _ExternalAiPolicyDialogState extends State<ExternalAiPolicyDialog> {
  ExternalAiPolicy? policy;
  bool busy = true;
  bool reviewed = false;
  _PolicyFailure? error;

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
        setState(() => error = _PolicyFailure.unavailable);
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
          error =
              failure.statusCode == 409
                  ? _PolicyFailure.changed
                  : _PolicyFailure.unconfirmed;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          policy = null;
          reviewed = false;
          error = _PolicyFailure.unconfirmed;
        });
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = policy;
    String t(String en, String ta) => uiText(context, en, ta);
    final errorMessage = switch (error) {
      _PolicyFailure.unavailable => t(
        'Policy unavailable. Reload to review the current version.',
        'கொள்கை கிடைக்கவில்லை. தற்போதைய பதிப்பை மீண்டும் ஏற்றிப் படிக்கவும்.',
      ),
      _PolicyFailure.changed => t(
        'The policy changed. Reload and review the new version.',
        'கொள்கை மாறிவிட்டது. புதிய பதிப்பை மீண்டும் ஏற்றிப் படிக்கவும்.',
      ),
      _PolicyFailure.unconfirmed => t(
        'Decision not confirmed. Reload to verify the current status.',
        'முடிவு உறுதிப்படுத்தப்படவில்லை. தற்போதைய நிலையை மீண்டும் ஏற்றிச் சரிபார்க்கவும்.',
      ),
      null => null,
    };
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
                if (errorMessage != null)
                  Semantics(liveRegion: true, child: Text(errorMessage)),
                if (!busy && current == null && error == null)
                  Text(
                    t(
                      'No approved external AI policy is published. AI requests remain unavailable.',
                      'அங்கீகரிக்கப்பட்ட வெளிப்புற AI கொள்கை வெளியிடப்படவில்லை. AI கோரிக்கைகளை அனுப்ப முடியாது.',
                    ),
                  ),
                if (current != null) ...[
                  Text(
                    t(
                      'Version: ${current.version}',
                      'பதிப்பு: ${current.version}',
                    ),
                  ),
                  Text(
                    current.accepted
                        ? t('Status: Accepted', 'நிலை: ஏற்கப்பட்டது')
                        : t('Status: Not accepted', 'நிலை: ஏற்கப்படவில்லை'),
                  ),
                  const Divider(),
                  SelectableText(current.text),
                  const Divider(),
                  if (!current.accepted)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        t(
                          'I have reviewed and accept this policy version.',
                          'இந்தக் கொள்கைப் பதிப்பைப் படித்து ஏற்கிறேன்.',
                        ),
                      ),
                      value: reviewed,
                      onChanged:
                          busy
                              ? null
                              : (v) => setState(() => reviewed = v ?? false),
                    ),
                  if (current.accepted)
                    Text(
                      t(
                        'Withdraw consent to stop future AI processing. Requests already sent cannot be recalled.',
                        'இனி AI செயலாக்கம் நடைபெறாமல் இருக்க ஒப்புதலைத் திரும்பப் பெறவும். ஏற்கெனவே அனுப்பிய கோரிக்கைகளைத் திரும்பப் பெற முடியாது.',
                      ),
                    ),
                ],
                const SizedBox(height: 8),
                Text(
                  t(
                    'After reviewing the policy, close this dialog and explicitly retry your AI request.',
                    'கொள்கையைப் படித்த பின் இந்த உரையாடலை மூடி, AI கோரிக்கையை மீண்டும் அனுப்பவும்.',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : load,
            child: Text(t('Reload', 'மீண்டும் ஏற்று')),
          ),
          if (current?.accepted == true)
            OutlinedButton(
              onPressed: busy ? null : () => decide(false),
              child: Text(
                t('Withdraw consent', 'ஒப்புதலைத் திரும்பப் பெறவும்'),
              ),
            ),
          if (current != null && !current.accepted)
            FilledButton(
              onPressed: busy || !reviewed ? null : () => decide(true),
              child: Text(t('Accept policy', 'கொள்கையை ஏற்கவும்')),
            ),
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(t('Close', 'மூடு')),
          ),
        ],
      ),
    );
  }
}
