import 'package:flutter/material.dart';

import '../../../core/auth/auth_session.dart';
import '../../../l10n/language_settings.dart';
import '../data/policy_center_repository.dart';

String policyTitle(BuildContext context, String key) => switch (key) {
  'terms' => uiText(
    context,
    'Terms and Conditions',
    'விதிமுறைகளும் நிபந்தனைகளும்',
  ),
  'privacy' => uiText(context, 'Privacy Policy', 'தனியுரிமைக் கொள்கை'),
  'external-ai' => uiText(context, 'External AI Policy', 'வெளிப்புற AI கொள்கை'),
  _ => key,
};

class PolicyDecisionHistory extends StatefulWidget {
  const PolicyDecisionHistory({super.key, required this.repository});
  final PolicyCenterRepository repository;

  @override
  State<PolicyDecisionHistory> createState() => _PolicyDecisionHistoryState();
}

class _PolicyDecisionHistoryState extends State<PolicyDecisionHistory> {
  static const _limit = 20;
  final _generation = authSession.generation;
  int _offset = 0;
  late Future<List<PolicyDecision>> _page = widget.repository.history(
    0,
    _limit,
  );

  @override
  void initState() {
    super.initState();
    authSession.addListener(_sessionChanged);
  }

  void _sessionChanged() {
    if (mounted && _generation != authSession.generation) setState(() {});
  }

  @override
  void dispose() {
    authSession.removeListener(_sessionChanged);
    super.dispose();
  }

  void _load(int offset) => setState(() {
    _offset = offset;
    _page = widget.repository.history(offset, _limit);
  });

  @override
  Widget build(BuildContext context) {
    String t(String en, String ta) => uiText(context, en, ta);
    return AlertDialog(
      title: Text(t('Policy decision history', 'கொள்கை முடிவு வரலாறு')),
      content: SizedBox(
        width: 560,
        child:
            _generation != authSession.generation
                ? Text(t('Your session changed.', 'உங்கள் அமர்வு மாறியுள்ளது.'))
                : FutureBuilder(
                  future: _page,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return TextButton(
                        onPressed: () => _load(_offset),
                        child: Text(
                          t(
                            'Retry loading history',
                            'வரலாற்றை மீண்டும் ஏற்றவும்',
                          ),
                        ),
                      );
                    }
                    final entries = snapshot.requireData;
                    return SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (entries.isEmpty)
                            Text(
                              t(
                                'No decisions on this page.',
                                'இந்தப் பக்கத்தில் முடிவுகள் இல்லை.',
                              ),
                            ),
                          for (final entry in entries)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${policyTitle(context, entry.key)} · ${entry.version}',
                              ),
                              subtitle: Text(
                                [
                                  entry.accepted
                                      ? t('Accepted', 'ஏற்கப்பட்டது')
                                      : t('Withdrawn', 'திரும்பப் பெறப்பட்டது'),
                                  if (entry.decidedAt case final date?)
                                    MaterialLocalizations.of(
                                      context,
                                    ).formatMediumDate(date.toLocal()),
                                ].join(' · '),
                              ),
                            ),
                          Wrap(
                            children: [
                              TextButton(
                                onPressed:
                                    _offset == 0
                                        ? null
                                        : () => _load(_offset - _limit),
                                child: Text(t('Previous', 'முந்தையது')),
                              ),
                              TextButton(
                                onPressed:
                                    entries.length < _limit
                                        ? null
                                        : () => _load(_offset + _limit),
                                child: Text(t('Next', 'அடுத்தது')),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(t('Close', 'மூடு')),
        ),
      ],
    );
  }
}
