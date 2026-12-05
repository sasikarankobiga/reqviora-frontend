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
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: LinearProgressIndicator(
                      semanticsLabel: uiText(context, 'Stitch operation in progress', 'Stitch செயல்பாடு நடைபெறுகிறது'),
                    ),
                  ),
                if (notice != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _localizedStitchNotice(context, notice!),
                        style: const TextStyle(color: muted),
                      ),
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

String _localizedStitchNotice(BuildContext context, String message) {
  if (Localizations.maybeLocaleOf(context)?.languageCode != 'ta') {
    return message;
  }
  const translations = <String, String>{
    'Confirm requirements in AI source review before generating a Stitch design.':
        'Stitch வடிவமைப்பை உருவாக்குவதற்கு முன் AI மூல மதிப்பாய்வில் தேவைகளை உறுதிப்படுத்தவும்.',
    'Select a screen kit or add screens in Step 2 first.':
        'முதலில் படி 2 இல் திரைத் தொகுப்பைத் தேர்ந்தெடுக்கவும் அல்லது திரைகளைச் சேர்க்கவும்.',
    'Design context exceeds 8,000 characters. Shorten the design instructions or project scope.':
        'வடிவமைப்புத் தகவல் 8,000 எழுத்துகளை மீறுகிறது. வழிமுறைகளை அல்லது திட்ட வரம்பைக் குறைக்கவும்.',
    'This draft has too many saved designs for another generation of up to 20 results.':
        'இந்த வரைவில் அதிகமான வடிவமைப்புகள் சேமிக்கப்பட்டுள்ளன. மேலும் 20 முடிவுகளை உருவாக்க முடியாது.',
    'Waiting for Stitch. Avoid retrying a generation until its result is known.':
        'Stitch முடிவுக்காகக் காத்திருக்கிறது. முடிவு தெரியும் வரை மீண்டும் முயற்சிக்க வேண்டாம்.',
    'Draft changed during generation. No result was applied. Check provider status before retrying.':
        'உருவாக்கத்தின் போது வரைவு மாறியது. எந்த முடிவும் பயன்படுத்தப்படவில்லை. மீண்டும் முயற்சிக்கும் முன் வழங்குநரின் நிலையைச் சரிபார்க்கவும்.',
    'Received provider designs, but references could not be saved. Check draft status.':
        'வடிவமைப்புகள் பெறப்பட்டன; ஆனால் குறிப்புகளைச் சேமிக்க முடியவில்லை. வரைவு நிலையைச் சரிபார்க்கவும்.',
    'Retrieving saved Stitch design…':
        'சேமித்த Stitch வடிவமைப்பு பெறப்படுகிறது…',
    'Editable semantic preview received.':
        'திருத்தக்கூடிய முன்னோட்டம் பெறப்பட்டது.',
    'The draft changed. Retrieve the design preview again before importing.':
        'வரைவு மாறிவிட்டது. இறக்குமதிக்கு முன் வடிவமைப்பு முன்னோட்டத்தை மீண்டும் பெறவும்.',
    'Editable screen is in your saved Studio draft. Close to continue editing.':
        'திருத்தக்கூடிய திரை Studio வரைவில் சேமிக்கப்பட்டுள்ளது. திருத்தத்தைத் தொடர மூடவும்.',
    'Import was not confirmed. Check draft status.':
        'இறக்குமதி உறுதிப்படுத்தப்படவில்லை. வரைவு நிலையைச் சரிபார்க்கவும்.',
    'Preview device changed. Retrieve the selected design again.':
        'முன்னோட்டச் சாதனம் மாறியுள்ளது. தேர்ந்தெடுத்த வடிவமைப்பை மீண்டும் பெறவும்.',
  };
  final received = RegExp(
    r'^Received (\d+) provider design\(s\)\. Select a reference to preview\.$',
  ).firstMatch(message);
  if (received != null) {
    return '${received.group(1)} வடிவமைப்புகள் பெறப்பட்டன. முன்னோட்டத்திற்கான குறிப்பைத் தேர்ந்தெடுக்கவும்.';
  }
  return translations[message] ?? message;
}
