part of 'studio_intake.dart';

extension _IntakePart6 on _StudioIntakePageState {
  List<Widget> _documentFields(
    BuildContext context,
    StudioController c,
    StudioDraft d,
    bool editable,
  ) => [
    heading(
      uiText(context, 'Documents', 'ஆவணங்கள்'),
      subtitle: uiText(
        context,
        'PDF, DOCX and TXT · 5 MB per file',
        'PDF, DOCX மற்றும் TXT · கோப்புக்கு 5 MB',
      ),
    ),
    const SizedBox(height: 10),
    OutlinedButton.icon(
      onPressed: !editable || busy ? null : () => upload(c),
      icon: const Icon(Icons.upload_file),
      label: Text(uiText(context, 'Upload document', 'ஆவணத்தைப் பதிவேற்று')),
    ),
    for (final name in List<String>.of(d.sourceNames))
      ListTile(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name),
            if (_documentReference(d, name) case final String reference)
              Text(reference, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        subtitle: Text(
          d.sourceTexts.containsKey(name)
              ? uiText(context, 'Text available', 'உரை கிடைக்கிறது')
              : uiText(
                context,
                'Text required for analysis',
                'பகுப்பாய்வுக்கு உரை தேவை',
              ),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextButton(
              onPressed:
                  !editable
                      ? null
                      : () async {
                        final generation = authSession.generation;
                        final originalText = d.sourceTexts[name];
                        final originalId = d.documentIds[name];

                        if (d.approved || !d.sourceNames.contains(name)) {
                          return;
                        }

                        final value = await _editIntakeDocument(
                          context,
                          title: uiText(
                            context,
                            'Review or add extracted text',
                            'பிரித்தெடுத்த உரையைப் பார் அல்லது சேர்',
                          ),
                          initial: originalText ?? '',
                          lines: 10,
                        );

                        if (!mounted ||
                            value == null ||
                            authSession.generation != generation ||
                            !identical(c.draft, d) ||
                            d.approved ||
                            !d.sourceNames.contains(name) ||
                            d.documentIds[name] != originalId ||
                            d.sourceTexts[name] != originalText) {
                          return;
                        }

                        c.change(() => d.sourceTexts[name] = value);
                      },
              child: Text(
                uiText(context, 'View / edit text', 'உரையைப் பார் / திருத்து'),
              ),
            ),
            IconButton(
              onPressed:
                  !editable || busy
                      ? null
                      : () => c.change(() {
                        d.sourceNames.remove(name);
                        d.sourceTexts.remove(name);
                        d.documentIds.remove(name);
                        d.documentReferences.remove(name);
                      }),
              icon: const Icon(Icons.delete_outline),
              tooltip: uiText(context, 'Remove document', 'ஆவணத்தை நீக்கு'),
            ),
          ],
        ),
      ),
  ];
}

Future<String?> _editIntakeDocument(
  BuildContext context, {
  required String title,
  String initial = '',
  int lines = 10,
}) {
  var editedText = initial;

  return showDialog<String>(
    context: context,
    builder:
        (dialogContext) => AlertDialog(
          title: Text(title),
          scrollable: true,
          content: SizedBox(
            width: 430,
            child: TextFormField(
              initialValue: initial,
              autofocus: true,
              maxLines: lines,
              onChanged: (value) => editedText = value,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(uiText(dialogContext, 'Cancel', 'ரத்து செய்')),
            ),
            FilledButton(
              onPressed: () {
                final value = editedText.trim();

                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: Text(uiText(dialogContext, 'Save', 'சேமி')),
            ),
          ],
        ),
  );
}
