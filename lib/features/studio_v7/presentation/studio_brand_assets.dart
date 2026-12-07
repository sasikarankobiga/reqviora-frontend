import 'dart:convert';
import 'package:flutter/material.dart';
import '../data/logo_picker.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_builder_labels.dart';
import '../../../l10n/language_settings.dart';

/// Project-specific branding. No application-wide theme or asset schema changes.
class StudioBrandAssets extends StatelessWidget {
  const StudioBrandAssets({super.key, required this.controller});
  final StudioController controller;

  Future<void> pick(BuildContext context, void Function(String) apply) async {
    if (controller.saving || controller.draft.approved) return;
    final draft = controller.draft;
    final revision = controller.localRevision;
    try {
      final data = await pickStudioLogo();
      if (data == null || !context.mounted || !identical(draft, controller.draft) ||
          revision != controller.localRevision || controller.saving || draft.approved) {
        return;
      }
      controller.change(() => apply(data));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(studioBuilderLabel(context, 'Image could not be loaded. Choose a supported image up to 500 KB.'))));
      }
    }
  }

  Future<void> addImage(BuildContext context) async {
    if (controller.saving || controller.draft.approved) return;
    final draft = controller.draft;
    final revision = controller.localRevision;
    try {
      final data = await pickStudioLogo();
      if (data == null || !context.mounted || !identical(draft, controller.draft) ||
          revision != controller.localRevision || controller.saving || draft.approved) {
        return;
      }
      final title = await editText(context, title: studioBuilderLabel(context, 'Name asset'), initial: 'Image ${draft.assets.length + 1}');
      if (title == null || !context.mounted || !identical(draft, controller.draft) ||
          revision != controller.localRevision || controller.saving || draft.approved ||
          draft.assets.length >= 8) {
        return;
      }
      controller.change(() => draft.assets.add({'name': title, 'data': data}));
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(studioBuilderLabel(context, 'Image could not be loaded.'))));
      }
    }
  }

  Widget image(Map<String, String> asset) {
    const fallback = SizedBox(width: 125, height: 75, child: Icon(Icons.broken_image_outlined));
    try {
      return Image.memory(base64Decode((asset['data'] ?? '').split('base64,').last),
        width: 125, height: 75, fit: BoxFit.cover, errorBuilder: (_, _, _) => fallback);
    } on FormatException {
      return fallback;
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: controller, builder: (context, _) {
    final d = controller.draft;
    final editable = !d.approved && !controller.saving;
    String label(String value) => studioBuilderLabel(context, value);
    return studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      heading(label('Logo & Assets'), subtitle: label('Project-only PNG, JPG or WEBP images up to 500 KB.')),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final name in ['Layers', 'Spark', 'Globe', 'Network'])
          ChoiceChip(label: Text(label(name)), selected: d.logoData == null && d.logoPreset == name,
            onSelected: editable ? (_) => controller.change(() {d.logoPreset = name; d.logoData = null;}) : null),
      ]),
      const SizedBox(height: 12),
      Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        logoPreview(d, size: 52),
        OutlinedButton.icon(
          onPressed: editable ? () => pick(context, (data) => d.logoData = data) : null,
          icon: const Icon(Icons.upload_file), label: Text(label('Upload / replace'))),
        if (d.logoData != null) TextButton(
          onPressed: editable ? () => controller.change(() => d.logoData = null) : null,
          child: Text(label('Remove'))),
      ]),
      const SizedBox(height: 16),
      Text(label('Illustration / icon style'), style: const TextStyle(fontWeight: FontWeight.w700)),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final icon in ['Spark', 'Heart', 'Book', 'Check', 'Bolt'])
          ChoiceChip(label: Text(label(icon)), selected: d.iconPreset == icon,
            onSelected: editable ? (_) => controller.change(() => d.iconPreset = icon) : null),
      ]),
      const Divider(height: 26),
      Wrap(spacing: 12, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
        Text(uiText(context, 'Project image library · ${d.assets.length}/8', 'திட்டப் படத் தொகுப்பு · ${d.assets.length}/8'), style: const TextStyle(fontWeight: FontWeight.w800)),
        OutlinedButton.icon(
          onPressed: editable && d.assets.length < 8 ? () => addImage(context) : null,
          icon: const Icon(Icons.add_photo_alternate_outlined), label: Text(label('Add image'))),
      ]),
      const SizedBox(height: 10),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final asset in List<Map<String, String>>.of(d.assets))
          SizedBox(width: 150, child: Column(children: [
            ClipRRect(borderRadius: BorderRadius.circular(8), child: image(asset)),
            Text(asset['name'] ?? label('Image'), maxLines: 1, overflow: TextOverflow.ellipsis),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(tooltip: label('Replace image'), icon: const Icon(Icons.swap_horiz),
                onPressed: editable ? () => pick(context, (data) {
                  if (d.assets.contains(asset)) asset['data'] = data;
                }) : null),
              IconButton(tooltip: label('Remove image'), icon: const Icon(Icons.delete_outline),
                onPressed: editable ? () => controller.change(() => d.assets.remove(asset)) : null),
            ]),
          ])),
      ]),
      if (d.assets.isEmpty) Text(label('No images uploaded yet. Uploads are saved per project.'),
        style: const TextStyle(color: muted, fontSize: 11)),
    ]));
  });
}
