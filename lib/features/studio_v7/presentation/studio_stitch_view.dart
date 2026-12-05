part of 'studio_stitch_dialog.dart';

extension _StitchView on _StudioStitchDialogState {
  Widget _buildStitch(BuildContext context) {
    final d = c.draft;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: Text(uiText(context, 'Google Stitch · design generation', 'Google Stitch · வடிவமைப்பு உருவாக்கம்')),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  uiText(context, 'Generate from confirmed requirements, selected screens and project styling. Imported screens are editable approximations; provider HTML and scripts are never executed.', 'உறுதிப்படுத்திய தேவைகள், தேர்ந்தெடுத்த திரைகள் மற்றும் திட்டத் தோற்றத்திலிருந்து வடிவமைப்பை உருவாக்குங்கள். இறக்குமதி செய்யப்பட்ட திரைகளைத் திருத்தலாம்; வழங்குநரின் HTML அல்லது ஸ்கிரிப்ட்கள் இயக்கப்படுவதில்லை.'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: prompt,
                  enabled: !busy,
                  maxLines: 3,
                  maxLength: 3000,
                  decoration: InputDecoration(
                    labelText: uiText(context, 'Design instructions', 'வடிவமைப்பு வழிமுறைகள்'),
                    hintText: uiText(context, 'Which selected screen should Stitch design?', 'தேர்ந்தெடுத்த எந்தத் திரையை Stitch வடிவமைக்க வேண்டும்?'),
                  ),
                ),
                DropdownButtonFormField<String>(
                  initialValue: device,
                  decoration: InputDecoration(labelText: uiText(context, 'Target device', 'இலக்குச் சாதனம்')),
                  items: [
                    for (final item in [
                      'MOBILE',
                      'DESKTOP',
                      'TABLET',
                      'AGNOSTIC',
                    ])
                      DropdownMenuItem(value: item, child: Text(switch (item) {
                        'MOBILE' => uiText(context, 'MOBILE', 'கையடக்கச் சாதனம்'),
                        'DESKTOP' => uiText(context, 'DESKTOP', 'கணினி'),
                        'TABLET' => uiText(context, 'TABLET', 'டேப்லெட்'),
                        _ => uiText(context, 'AGNOSTIC', 'எந்தச் சாதனமும்'),
                      })),
                  ],
                  onChanged: busy ? null : _changeDevice,
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: consent,
                  title: Text(
                    uiText(context, 'I consent to sending confirmed requirements and project design context to Stitch.', 'உறுதிப்படுத்திய தேவைகளையும் திட்ட வடிவமைப்புத் தகவல்களையும் Stitch-க்கு அனுப்ப ஒப்புக்கொள்கிறேன்.'),
                  ),
                  onChanged:
                      busy
                          ? null
                          : (v) => _refreshStitch(() => consent = v ?? false),
                ),
                ExternalAiPolicyButton(disabled: busy),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed:
                          busy || !consent || !c.canUseServerAi
                              ? null
                              : () => _generate(),
                      icon: const Icon(Icons.auto_awesome),
                      label: Text(uiText(context, 'Generate screens', 'திரைகளை உருவாக்கு')),
                    ),
                    if (hasSavedSelection)
                      OutlinedButton(
                        onPressed:
                            busy || !consent || !c.canUseServerAi
                                ? null
                                : () => _generate(design: selected),
                        child: Text(uiText(context, 'Generate variant', 'மாற்று வடிவமைப்பை உருவாக்கு')),
                      ),
                  ],
                ),
                if (busy)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(),
                  ),
                if (notice != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(notice!, style: const TextStyle(color: muted)),
                    ),
                  ),
                for (final item in d.stitchDesigns)
                  ListTile(
                    title: Text(item['name'] ?? uiText(context, 'Stitch design', 'Stitch வடிவமைப்பு')),
                    subtitle: Text(
                      selected?.ref == item['designRef']
                          ? uiText(context, 'Selected', 'தேர்ந்தெடுக்கப்பட்டது')
                          : uiText(context, 'Saved provider reference', 'சேமிக்கப்பட்ட வழங்குநர் குறிப்பு'),
                    ),
                    trailing: const Icon(Icons.preview_outlined),
                    enabled: !busy,
                    onTap: () => _preview(StudioDesignRef.fromJson(item)),
                  ),
                if (hasCurrentPreview) ...[
                  const Divider(),
                  Text('${uiText(context, 'Editable preview', 'திருத்தக்கூடிய முன்னோட்டம்')} · ${preview!.name}'),
                  Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: PreviewPhone(
                        draft: d,
                        screen: preview,
                        wide: device != 'MOBILE',
                        device: switch (device) {
                          'MOBILE' => 'Mobile',
                          'TABLET' => 'Tablet',
                          _ => 'Desktop',
                        },
                        state: 'Default',
                      ),
                    ),
                  ),
                  Text(
                    uiText(context, 'Import appends the screen without replacing existing edits. Assign its features and interactions in the builder.', 'இறக்குமதி ஏற்கெனவே செய்த திருத்தங்களை மாற்றாமல் திரையைச் சேர்க்கும். அதன் அம்சங்களையும் ஊடாடல்களையும் வடிவமைப்பியில் அமைக்கவும்.'),
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed:
                        busy || !c.canUseServerAi || !hasCurrentPreview
                            ? null
                            : _import,
                    icon: const Icon(Icons.download_outlined),
                    label: Text(uiText(context, 'Import and save editable screen', 'திருத்தக்கூடிய திரையை இறக்குமதி செய்து சேமி')),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: Text(uiText(context, 'Close', 'மூடு')),
          ),
        ],
      ),
    );
  }
}
