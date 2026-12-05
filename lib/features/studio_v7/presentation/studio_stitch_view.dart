part of 'studio_stitch_dialog.dart';

extension _StitchView on _StudioStitchDialogState {
  Widget _buildStitch(BuildContext context) {
    final d = c.draft;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text('Google Stitch · design generation'),
        content: SizedBox(
          width: 600,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Generate from confirmed requirements, selected screens and project styling. Imported screens are editable approximations; provider HTML and scripts are never executed.',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: prompt,
                  enabled: !busy,
                  maxLines: 3,
                  maxLength: 3000,
                  decoration: const InputDecoration(
                    labelText: 'Design instructions',
                    hintText: 'Which selected screen should Stitch design?',
                  ),
                ),
                DropdownButtonFormField<String>(
                  initialValue: device,
                  decoration: const InputDecoration(labelText: 'Target device'),
                  items: [
                    for (final item in [
                      'MOBILE',
                      'DESKTOP',
                      'TABLET',
                      'AGNOSTIC',
                    ])
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: busy ? null : _changeDevice,
                ),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: consent,
                  title: const Text(
                    'I consent to sending confirmed requirements and project design context to Stitch.',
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
                      label: const Text('Generate screens'),
                    ),
                    if (hasSavedSelection)
                      OutlinedButton(
                        onPressed:
                            busy || !consent || !c.canUseServerAi
                                ? null
                                : () => _generate(design: selected),
                        child: const Text('Generate variant'),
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
                    child: Text(notice!, style: const TextStyle(color: muted)),
                  ),
                for (final item in d.stitchDesigns)
                  ListTile(
                    title: Text(item['name'] ?? 'Stitch design'),
                    subtitle: Text(
                      selected?.ref == item['designRef']
                          ? 'Selected'
                          : 'Saved provider reference',
                    ),
                    trailing: const Icon(Icons.preview_outlined),
                    enabled: !busy,
                    onTap: () => _preview(StudioDesignRef.fromJson(item)),
                  ),
                if (hasCurrentPreview) ...[
                  const Divider(),
                  Text('Editable preview · ${preview!.name}'),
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
                  const Text(
                    'Import appends the screen without replacing existing edits. Assign its features and interactions in the builder.',
                  ),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    onPressed:
                        busy || !c.canUseServerAi || !hasCurrentPreview
                            ? null
                            : _import,
                    icon: const Icon(Icons.download_outlined),
                    label: const Text('Import and save editable screen'),
                  ),
                ],
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: busy ? null : () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
