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
            'AI prompt & human review',
            subtitle:
                'Gemini builder suggestions use the configured backend. Review each suggestion before saving it.',
          ),
          const SizedBox(height: 10),
          TextFormField(
            key: ValueKey('prompt-${c.projectId}'),
            initialValue: d.aiPrompt,
            maxLines: 3,
            maxLength: 4000,
            enabled: !disabled && jobId == null && requestKey == null,
            decoration: const InputDecoration(
              labelText: 'Describe screens, features or design improvements',
            ),
            onChanged: (v) => c.change(() => d.aiPrompt = v),
          ),
          Material(
            type: MaterialType.transparency,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: consent,
              title: const Text(
                'I consent to sending project context and this prompt to the configured AI provider.',
              ),
              onChanged:
                  disabled ? null : (v) => _update(() => consent = v ?? false),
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
                            (!consent && jobId == null)
                        ? null
                        : _submit,
                icon: Icon(
                  busy ? Icons.hourglass_top : Icons.auto_awesome,
                  size: 18,
                ),
                label: Text(
                  busy
                      ? 'Waiting for provider…'
                      : jobId != null
                      ? 'Resume job'
                      : requestKey != null
                      ? 'Retry submission'
                      : 'Request AI suggestions',
                ),
              ),
              if (jobId != null)
                OutlinedButton(
                  onPressed:
                      cancelling || c.saving || !c.canUseServerAi
                          ? null
                          : _cancel,
                  child: const Text('Cancel job'),
                ),
              if (requestKey != null && jobId == null && !busy)
                TextButton(
                  onPressed:
                      () => _update(() {
                        requestKey = null;
                        requestContext = null;
                      }),
                  child: const Text('Discard pending request'),
                ),
            ],
          ),
          if (isLocalDemo)
            const Text(
              'AI requires a connected backend. Manual editing is available.',
            ),
          if (status != null)
            Padding(
              padding: const EdgeInsets.only(top: 9),
              child: Text(
                status!,
                style: const TextStyle(fontSize: 12, color: muted),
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
                          child: const Text('Accept'),
                        ),
                        TextButton(
                          onPressed:
                              disabled
                                  ? null
                                  : () async {
                                    final generation = _generation;
                                    final originalDraft = c.draft;
                                    final originalRevision = c.localRevision;
                                    final originalTitle = item['title'];
                                    final value = await editText(
                                      context,
                                      title: 'Edit suggestion',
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
                                    c.change(
                                      () => item['title'] = value.trim(),
                                    );
                                    _update(() {});
                                  },
                          child: const Text('Edit'),
                        ),
                        TextButton(
                          onPressed:
                              disabled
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
                          child: const Text('Reject'),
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
            label: const Text('Save reviewed suggestions'),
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
      () =>
          status =
              'Suggestion accepted locally. Save reviewed suggestions to persist.',
    );
  }
}
