part of 'studio_ai_prompt.dart';

extension _StudioAiPromptView on _StudioAiPromptState {
  Widget _buildPrompt(BuildContext context) {
    final c = widget.controller;
    final d = c.draft;
    final disabled = !c.canUseServerAi || busy || cancelling || c.saving;
    return studioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          heading(
            uiText(context, 'AI prompt & human review', 'AI வழிமுறையும் மனித மதிப்பாய்வும்'),
            subtitle: uiText(context, 'Gemini builder suggestions use the configured backend. Review each suggestion before saving it.', 'Gemini பரிந்துரைகள் இணைக்கப்பட்ட பின்தளத்தைப் பயன்படுத்துகின்றன. சேமிக்கும் முன் ஒவ்வொரு பரிந்துரையையும் மதிப்பாய்வு செய்யவும்.'),
          ),
          const SizedBox(height: 10),
          TextFormField(
            key: ValueKey('prompt-${c.projectId}'),
            initialValue: d.aiPrompt,
            maxLines: 3,
            maxLength: 4000,
            enabled: !disabled && jobId == null && requestKey == null,
            decoration: InputDecoration(
              labelText: uiText(context, 'Describe screens, features or design improvements', 'திரைகள், அம்சங்கள் அல்லது வடிவமைப்பு மேம்பாடுகளை விவரிக்கவும்'),
            ),
            onChanged: (v) => c.change(() => d.aiPrompt = v),
          ),
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: consent,
              title: Text(
                uiText(context, 'I consent to sending project context and this prompt to the configured AI provider.', 'திட்டத் தகவல்களையும் இந்த வழிமுறையையும் இணைக்கப்பட்ட AI வழங்குநருக்கு அனுப்ப ஒப்புக்கொள்கிறேன்.'),
              ),
              onChanged: disabled
                  ? null
                  : (v) => _update(() => consent = v ?? false),
            ),
          ),
          ExternalAiPolicyButton(disabled: busy),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed:
                    disabled ||
                        cancelling ||
                        _completedJobId != null ||
                        (!consent && jobId == null && !_unresolvedSubmission)
                    ? null
                    : _submit,
                icon: Icon(
                  busy ? Icons.hourglass_top : Icons.auto_awesome,
                  size: 18,
                ),
                label: Text(
                  busy
                      ? uiText(context, 'Waiting for provider…', 'வழங்குநரின் முடிவுக்காகக் காத்திருக்கிறது…')
                      : jobId != null
                      ? uiText(context, 'Resume job', 'பணியைத் தொடரவும்')
                      : requestKey != null
                      ? _receiptText('Check submission', 'கோரிக்கையைச் சரிபார்')
                      : uiText(context, 'Request AI suggestions', 'AI பரிந்துரைகளைக் கோரவும்'),
                ),
              ),
              if (jobId != null)
                OutlinedButton(
                  onPressed: cancelling || c.saving || !c.canUseServerAi
                      ? null
                      : _cancel,
                  child: Text(uiText(context, 'Cancel job', 'பணியை ரத்து செய்')),
                ),
              if (_unresolvedSubmission)
                Text(
                  _receiptText(
                    'Check the previous submission before starting another AI job.',
                    'புதிய AI பணியைத் தொடங்கும் முன் முந்தைய கோரிக்கையைச் சரிபார்க்கவும்.',
                  ),
                ),
            ],
          ),
          if (isLocalDemo)
            Text(
              uiText(context, 'AI requires a connected backend. Manual editing is available.', 'AI செயல்பட பின்தள இணைப்பு தேவை. கைமுறை திருத்தம் கிடைக்கிறது.'),
            ),
          if (status != null)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Semantics(
                liveRegion: true,
                child: Text(
                  _localizedAiStatus(context, status!),
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
              ),
            ),
          const SizedBox(height: 11),
          for (final item in d.aiSuggestions.where(
            (s) => s['status'] == 'pending',
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: studioCard(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "${item['kind']}: ${item['title']}",
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Wrap(
                      spacing: 7,
                      children: [
                        TextButton(
                          onPressed: disabled ? null : () => _accept(item),
                          child: Text(uiText(context, 'Accept', 'ஏற்றுக்கொள்')),
                        ),
                        TextButton(
                          onPressed: disabled
                              ? null
                              : () async {
                                  final generation = _generation;
                                  final originalDraft = c.draft;
                                  final originalRevision = c.localRevision;
                                  final originalTitle = item['title'];
                                  final value = await editText(
                                    context,
                                    title: uiText(context, 'Edit suggestion', 'பரிந்துரையைத் திருத்து'),
                                    initial: item['title'] ?? '',
                                    lines: 3,
                                  );
                                  if (!_current(c, generation) ||
                                      !identical(c.draft, originalDraft) ||
                                      c.localRevision != originalRevision ||
                                      !c.draft.aiSuggestions.any(
                                        (entry) => identical(entry, item),
                                      ) ||
                                      item['status'] != 'pending' ||
                                      item['title'] != originalTitle ||
                                      !c.canUseServerAi ||
                                      busy ||
                                      c.saving ||
                                      value == null ||
                                      value.trim().isEmpty ||
                                      value.length > 620) {
                                    return;
                                  }
                                  c.change(() => item['title'] = value.trim());
                                  _update(() {});
                                },
                          child: Text(uiText(context, 'Edit', 'திருத்து')),
                        ),
                        TextButton(
                          onPressed: disabled
                              ? null
                              : () {
                                  if (!c.canUseServerAi ||
                                      busy ||
                                      cancelling ||
                                      c.saving ||
                                      !identical(widget.controller, c) ||
                                      !c.draft.aiSuggestions.any(
                                        (entry) => identical(entry, item),
                                      ) ||
                                      item['status'] != 'pending') {
                                    return;
                                  }
                                  c.change(() => item['status'] = 'rejected');
                                  _update(() {});
                                },
                          child: Text(uiText(context, 'Reject', 'நிராகரி')),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          for (final item in d.aiSuggestions.where(
            (s) =>
                s['status'] == 'accepted' &&
                ['role', 'navigation', 'next step'].contains(s['kind']),
          ))
            ListTile(
              dense: true,
              title: Text(item['title'] ?? ''),
              subtitle: Text(
                "Accepted ${item['kind']} note — use during manual design review",
              ),
            ),
          OutlinedButton.icon(
            onPressed: disabled ? null : _save,
            icon: const Icon(Icons.save_outlined),
            label: Text(uiText(context, 'Save reviewed suggestions', 'மதிப்பாய்வு செய்த பரிந்துரைகளைச் சேமி')),
          ),
        ],
      ),
    );
  }

  void _accept(Map<String, String> item) {
    final c = widget.controller;
    if (!c.canUseServerAi || busy || cancelling || c.saving) return;
    final d = c.draft;
    if (!d.aiSuggestions.any((entry) => identical(entry, item)) ||
        item['status'] != 'pending') {
      return;
    }
    final title = (item['title'] ?? '').trim();
    if (title.trim().isEmpty) return;
    if (item['kind'] == 'feature' && d.screens.isEmpty) {
      _update(() => status = 'Select a screen before accepting a feature.');
      return;
    }
    c.change(() {
      switch (item['kind']) {
        case 'audience':
          if (!d.audiences.any(
            (value) => value.trim().toLowerCase() == title.toLowerCase(),
          )) {
            d.audiences.add(title);
          }
          d.audience = d.audiences.join(', ');
        case 'screen':
          if (!d.screens.any(
            (s) => s.name.trim().toLowerCase() == title.toLowerCase(),
          )) {
            d.screens.add(
              StudioScreen(id: c.newId(), name: title, features: []),
            );
            d.screenSuggestionsShown = true;
          }
        case 'feature':
          final selected =
              d.screens.where((s) => s.id == d.selectedScreenId).firstOrNull ??
              d.screens.first;
          if (!selected.features.any(
            (value) => value.trim().toLowerCase() == title.toLowerCase(),
          )) {
            selected.features.add(title);
          }
        case 'requirement':
          d.idea = '${d.idea}\n$title'.trim();
      }
      item['status'] = 'accepted';
    });
    _update(
      () => status =
          'Suggestion accepted locally. Save reviewed suggestions to persist.',
    );
  }
}
