part of 'project_overview_page.dart';

typedef _ProjectEdit = ({String name, String description, String category});

class _EditProjectDialog extends StatefulWidget {
  const _EditProjectDialog({required this.draft});

  final ProjectDraft draft;

  @override
  State<_EditProjectDialog> createState() => _EditProjectDialogState();
}

class _EditProjectDialogState extends State<_EditProjectDialog> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.draft.name);
  late final description = TextEditingController(
    text: widget.draft.description,
  );
  late final category = TextEditingController(text: widget.draft.category);

  @override
  void dispose() {
    name.dispose();
    description.dispose();
    category.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(uiText(context, 'Edit project', 'திட்டத்தைத் திருத்து')),
    content: SingleChildScrollView(
      child: Form(
        key: form,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const ValueKey('edit-project-name'),
              controller: name,
              maxLength: 200,
              decoration: InputDecoration(
                labelText: uiText(context, 'Project name', 'திட்டப் பெயர்'),
              ),
              validator:
                  (value) =>
                      (value?.trim().length ?? 0) < 2
                          ? uiText(
                            context,
                            'Enter at least 2 characters.',
                            'குறைந்தது 2 எழுத்துகளை உள்ளிடவும்.',
                          )
                          : null,
            ),
            TextFormField(
              controller: description,
              maxLength: 4000,
              minLines: 2,
              maxLines: 5,
              decoration: InputDecoration(
                labelText: uiText(context, 'Description', 'விளக்கம்'),
              ),
            ),
            TextFormField(
              controller: category,
              maxLength: 120,
              decoration: InputDecoration(
                labelText: uiText(context, 'Category', 'வகை'),
              ),
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(uiText(context, 'Cancel', 'ரத்து')),
      ),
      FilledButton(
        key: const ValueKey('save-project-edit'),
        onPressed: () {
          if (!(form.currentState?.validate() ?? false)) return;
          Navigator.pop<_ProjectEdit>(context, (
            name: name.text,
            description: description.text,
            category: category.text,
          ));
        },
        child: Text(uiText(context, 'Save', 'சேமி')),
      ),
    ],
  );
}
