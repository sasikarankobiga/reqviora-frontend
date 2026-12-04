import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../projects/application/projects_providers.dart';
import '../data/studio_ai_repository.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import '../../privacy/presentation/external_ai_policy_dialog.dart';

/// Shows the semantic import preview, not executable provider HTML.
class StudioStitchDialog extends ConsumerStatefulWidget {
  const StudioStitchDialog({super.key, required this.controller});
  final StudioController controller;

  @override
  ConsumerState<StudioStitchDialog> createState() => _StudioStitchDialogState();
}

class _StudioStitchDialogState extends ConsumerState<StudioStitchDialog> {
  final prompt = TextEditingController();
  bool consent = false;
  bool busy = false;
  late String device;
  String? notice;
  StudioDesignRef? selected;
  StudioScreen? preview;

  StudioController get c => widget.controller;
  StudioAiRepository get repository =>
      StudioAiRepository(ref.read(apiClientProvider), c.projectId);

  @override
  void initState() {
    super.initState();
    device = c.draft.target == 'Mobile' ? 'MOBILE' : 'DESKTOP';
  }

  @override
  void dispose() {
    prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = c.draft;
    return PopScope(
      canPop: !busy,
      child: AlertDialog(
        title: const Text('Google Stitch · design generation'),
        content: SizedBox(width: 600, child: SingleChildScrollView(child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Generate from confirmed requirements, selected screens and project styling. Imported screens are editable approximations; provider HTML and scripts are never executed.'),
            const SizedBox(height: 12),
            TextField(controller: prompt, enabled: !busy, maxLines: 3, maxLength: 3000,
              decoration: const InputDecoration(
                labelText: 'Design instructions',
                hintText: 'Which selected screen should Stitch design?',
              )),
            DropdownButtonFormField<String>(
              initialValue: device,
              decoration: const InputDecoration(labelText: 'Target device'),
              items: [for (final item in ['MOBILE', 'DESKTOP', 'TABLET', 'AGNOSTIC'])
                DropdownMenuItem(value: item, child: Text(item))],
              onChanged: busy ? null : (v) => setState(() => device = v ?? device),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero, value: consent,
              title: const Text('I consent to sending confirmed requirements and project design context to Stitch.'),
              onChanged: busy ? null : (v) => setState(() => consent = v ?? false),
            ),
            ExternalAiPolicyButton(disabled: busy),
            Wrap(spacing: 8, runSpacing: 8, children: [
              FilledButton.icon(
                onPressed: busy || !consent || !c.canUseServerAi ? null : () => _generate(),
                icon: const Icon(Icons.auto_awesome), label: const Text('Generate screens'),
              ),
              if (selected != null) OutlinedButton(
                onPressed: busy || !consent ? null : () => _generate(design: selected),
                child: const Text('Generate variant'),
              ),
            ]),
            if (busy) const Padding(
              padding: EdgeInsets.symmetric(vertical: 12), child: LinearProgressIndicator(),
            ),
            if (notice != null) Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(notice!, style: const TextStyle(color: muted)),
            ),
            for (final item in d.stitchDesigns)
              ListTile(
                title: Text(item['name'] ?? 'Stitch design'),
                subtitle: Text(selected?.ref == item['designRef'] ? 'Selected' : 'Saved provider reference'),
                trailing: const Icon(Icons.preview_outlined),
                enabled: !busy,
                onTap: () => _preview(StudioDesignRef.fromJson(item)),
              ),
            if (preview != null) ...[
              const Divider(),
              Text('Editable preview · ${preview!.name}'),
              Center(child: FittedBox(fit: BoxFit.scaleDown,
                child: PreviewPhone(draft: d, screen: preview, wide: device != 'MOBILE',
                  device: device == 'MOBILE' ? 'Mobile' : 'Desktop', state: 'Default'))),
              const Text('Import appends the screen without replacing existing edits. Assign its features and interactions in the builder.'),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: busy || !c.canUseServerAi ? null : _import,
                icon: const Icon(Icons.download_outlined), label: const Text('Import and save editable screen'),
              ),
            ],
          ],
        ))),
        actions: [
          TextButton(onPressed: busy ? null : () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  Future<void> _run(Future<void> Function() action) async {
    if (busy || c.saving || !c.canUseServerAi) return;
    setState(() { busy = true; notice = null; });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => notice = studioAiError(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _generate({StudioDesignRef? design}) => _run(() async {
    if (!consent) return;
    final repo = repository;
    final confirmed = await repo.confirmedRequirements();
    if (!mounted) return;
    if (confirmed.isEmpty) {
      setState(() => notice = 'Confirm requirements in AI source review before generating a Stitch design.');
      return;
    }
    final d = c.draft;
    if (d.screens.isEmpty) {
      setState(() => notice = 'Select a screen kit or add screens in Step 2 first.');
      return;
    }
    String hex(int value) => '#${(value & 0xffffff).toRadixString(16).padLeft(6, '0')}';
    final text = 'Project: ${d.name}\nCategory: ${d.category}\n'
        'Confirmed requirements:\n${confirmed.join("\n")}\n'
        'Selected kit screens and features: ${d.screens.map((s) => "${s.name}: ${s.features.join(", ")}").join("; ")}\n'
        'Audience: ${d.audiences.join(", ")}\n'
        'Theme: ${d.dark ? "dark" : "light"}, primary ${hex(d.primaryColor)}, accent ${hex(d.accentColor)}, '
        'background ${hex(d.backgroundColor)}, typography ${d.font}, component pack ${d.componentPack}.\n'
        'Instructions: ${prompt.text.trim()}';
    if (text.length > 8000) {
      setState(() => notice = 'Design context exceeds 8,000 characters. Shorten the design instructions or project scope.');
      return;
    }
    if (d.stitchDesigns.length > 20) {
      setState(() => notice = 'This draft has too many saved designs for another generation of up to 20 results.');
      return;
    }
    setState(() => notice = 'Waiting for Stitch. Avoid retrying a generation until its result is known.');
    final results = await repo.generate(text, device, designRef: design?.ref);
    if (!mounted) return;
    repo.ensureSession();
    if (!c.canUseServerAi) return;
    final current = c.draft;
    c.change(() {
      for (final result in results) {
        if (current.stitchDesigns.length < 40 &&
            !current.stitchDesigns.any((item) => item['designRef'] == result.ref)) {
          current.stitchDesigns.add({'designRef': result.ref, 'name': result.name});
        }
      }
    });
    selected = results.first;
    preview = null;
    final saved = await c.save(ref.read(apiClientProvider));
    if (!mounted) return;
    setState(() => notice = saved
        ? 'Received ${results.length} provider design(s). Select a reference to preview.'
        : 'Received provider designs, but references could not be saved. Check draft status.');
  });

  Future<void> _preview(StudioDesignRef design) => _run(() async {
    final repo = repository;
    // Do not leave a previous design importable when another retrieval fails.
    setState(() {
      selected = design;
      preview = null;
      notice = 'Retrieving saved Stitch design…';
    });
    final retrieved = await repo.retrieve(design.ref);
    final result = await repo.preview(retrieved.ref);
    if (!mounted || !c.canUseServerAi) return;
    repo.ensureSession();
    setState(() { selected = retrieved; preview = result; notice = 'Editable semantic preview received.'; });
  });

  Future<void> _import() => _run(() async {
    final design = selected;
    final screen = preview;
    if (design == null || screen == null) return;
    final ok = await c.importStitchDesign(ref.read(apiClientProvider), design.ref, screen.id);
    if (!mounted) return;
    setState(() => notice = ok
        ? 'Editable screen is in your saved Studio draft. Close to continue editing.'
        : c.error ?? 'Import was not confirmed. Check draft status.');
  });
}
