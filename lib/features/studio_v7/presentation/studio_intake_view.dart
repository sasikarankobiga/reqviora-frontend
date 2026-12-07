part of 'studio_intake.dart';

extension _IntakePart4 on _StudioIntakePageState {
  Widget _buildIntake(BuildContext context) {
    final c = studioFor(widget.projectId);
    return StudioShell(
      projectId: widget.projectId,
      title: uiText(context, 'Idea & sources', 'யோசனையும் மூலங்களும்'),
      child: AnimatedBuilder(
        animation: c,
        builder: (context, _) {
          if (c.loading || !c.loaded) {
            return const Center(child: CircularProgressIndicator());
          }
          final d = c.draft;
          final editable = !d.approved && !c.saving;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(
                uiText(
                  context,
                  'Tell us about your idea',
                  'உங்கள் யோசனையைப் பற்றிச் சொல்லுங்கள்',
                ),
                subtitle: uiText(
                  context,
                  'Use one or combine several input methods.',
                  'ஒன்று அல்லது பல உள்ளீட்டு முறைகளைப் பயன்படுத்தவும்.',
                ),
              ),
              const SizedBox(height: 16),
              studioCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 12,
                      runSpacing: 10,
                      children: [
                        for (final item in [
                          ('Type', Icons.keyboard_outlined),
                          ('Voice', Icons.mic_none),
                          ('Documents', Icons.upload_file_outlined),
                        ])
                          ChoiceChip(
                            avatar: Icon(item.$2, color: violet),
                            label: Text(
                              uiText(context, item.$1, switch (item.$1) {
                                'Type' => 'எழுத்து',
                                'Voice' => 'குரல்',
                                _ => 'ஆவணங்கள்',
                              }),
                            ),
                            selected: mode == item.$1,
                            onSelected:
                                (_) => _refreshIntake(() => mode = item.$1),
                          ),
                      ],
                    ),
                    const Divider(height: 28),
                    if (mode == 'Type')
                      TextFormField(
                        key: ValueKey('idea-${widget.projectId}'),
                        initialValue: d.typedBrief ?? d.idea,
                        enabled: editable,
                        maxLines: 8,
                        decoration: InputDecoration(
                          labelText: uiText(
                            context,
                            'Project brief',
                            'திட்டச் சுருக்கம்',
                          ),
                          hintText: uiText(
                            context,
                            'Describe your requirements...',
                            'உங்கள் தேவைகளை விவரிக்கவும்...',
                          ),
                        ),
                        onChanged:
                            (v) => c.change(() {
                              d.typedBrief = v;
                              d.idea = v;
                            }),
                      ),
                    if (mode == 'Voice')
                      ..._voiceFields(context, c, d, editable),
                    if (mode == 'Documents')
                      ..._documentFields(context, c, d, editable),
                    if (!isLocalDemo &&
                        mode == 'Voice' &&
                        audio != null &&
                        !hasCurrentTranscription &&
                        !recording)
                      OutlinedButton(
                        onPressed:
                            !editable || busy || dictating || voiceBusy
                                ? null
                                : () => transcribe(c),
                        child: Text(
                          uiText(
                            context,
                            'Transcribe with server',
                            'பின்தளம் மூலம் உரையாக மாற்று',
                          ),
                        ),
                      ),
                    if (!isLocalDemo && mode == 'Documents')
                      for (final name in d.sourceNames.where(
                        (name) =>
                            d.documentIds.containsKey(name) &&
                            !d.sourceTexts.containsKey(name),
                      )) ...[
                        TextButton(
                          onPressed:
                              !editable || busy
                                  ? null
                                  : () => parseDocument(c, name),
                          child: Text(
                            uiText(
                              context,
                              'Retry server extraction: $name',
                              'உரை பிரித்தெடுத்தலை மீண்டும் முயற்சி செய்: $name',
                            ),
                          ),
                        ),
                        if (name.toLowerCase().endsWith('.pdf'))
                          TextButton(
                            onPressed:
                                !editable || busy
                                    ? null
                                    : () =>
                                        parseDocument(c, name, useOcr: true),
                            child: Text(
                              uiText(
                                context,
                                'Use external OCR: $name',
                                'வெளிப்புற OCR பயன்படுத்து: $name',
                              ),
                            ),
                          ),
                      ],
                    if (busy) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(),
                      const SizedBox(height: 6),
                      Text(
                        uiText(
                          context,
                          'Processing source data...',
                          'மூலத் தரவு செயலாக்கப்படுகிறது...',
                        ),
                        style: const TextStyle(color: muted, fontSize: 12),
                      ),
                    ],
                    if (!isLocalDemo) ExternalAiPolicyButton(disabled: busy),
                    if (notice != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: Text(
                          notice!,
                          style: const TextStyle(color: muted),
                        ),
                      ),
                    const SizedBox(height: 18),
                    Wrap(
                      spacing: 7,
                      children: [
                        studioTag(
                          d.idea.trim().isEmpty
                              ? uiText(
                                context,
                                'No typed brief',
                                'திட்டச் சுருக்கம் இல்லை',
                              )
                              : uiText(
                                context,
                                'Typed brief',
                                'திட்டச் சுருக்கம்',
                              ),
                        ),
                        studioTag(
                          d.voiceTranscript.isEmpty
                              ? uiText(
                                context,
                                'No transcript',
                                'குரல் உரை இல்லை',
                              )
                              : uiText(
                                context,
                                'Transcript added',
                                'குரல் உரை சேர்க்கப்பட்டது',
                              ),
                        ),
                        studioTag(
                          uiText(
                            context,
                            '${d.sourceNames.length} documents',
                            '${d.sourceNames.length} ஆவணங்கள்',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        TextButton(
                          onPressed: () => context.go('/projects'),
                          child: Text(
                            uiText(
                              context,
                              'Back to projects',
                              'திட்டங்களுக்குத் திரும்பு',
                            ),
                          ),
                        ),
                        if (!isLocalDemo)
                          OutlinedButton(
                            onPressed:
                                !editable ||
                                        busy ||
                                        recording ||
                                        dictating ||
                                        voiceBusy
                                    ? null
                                    : () => openAiReview(c),
                            child: Text(
                              uiText(
                                context,
                                'Save and open AI source review',
                                'சேமித்து AI மூல மதிப்பாய்வைத் திற',
                              ),
                            ),
                          ),
                        FilledButton.icon(
                          onPressed:
                              !editable ||
                                      busy ||
                                      recording ||
                                      dictating ||
                                      voiceBusy
                                  ? null
                                  : () => analyze(c),
                          icon: const Icon(Icons.auto_awesome),
                          label: Text(
                            uiText(
                              context,
                              'Prepare & Continue',
                              'தயாரித்து தொடரவும்',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
