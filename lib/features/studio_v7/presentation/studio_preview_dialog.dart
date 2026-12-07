import 'package:flutter/material.dart';

import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';
import 'studio_live_preview.dart';

Future<void> showStudioPreview(
  BuildContext context,
  StudioController controller,
  int step,
) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _StudioPreviewDialog(controller: controller, step: step),
  );
}

class _StudioPreviewDialog extends StatefulWidget {
  const _StudioPreviewDialog({required this.controller, required this.step});

  final StudioController controller;
  final int step;

  @override
  State<_StudioPreviewDialog> createState() => _StudioPreviewDialogState();
}

class _StudioPreviewDialogState extends State<_StudioPreviewDialog> {
  bool maximized = false;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final step = widget.step.clamp(1, 8);
    String t(String en, String ta) => uiText(context, en, ta);

    final width =
        maximized
            ? size.width - 24
            : (size.width - 48).clamp(240.0, 620.0).toDouble();

    final height =
        maximized
            ? size.height - 24
            : (size.height * .85).clamp(200.0, 1000.0).toDouble();

    return Dialog(
      insetPadding: EdgeInsets.all(maximized ? 8 : 20),
      clipBehavior: Clip.antiAlias,
      child: SizedBox(
        key: const ValueKey('studio-preview-panel'),
        width: width,
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      t('Live preview · Step $step of 8', 'நேரடி முன்னோட்டம் · படி $step / 8'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('studio-preview-maximize'),
                    tooltip: maximized
                        ? t('Restore preview', 'முன்னோட்ட அளவை மீட்டமை')
                        : t('Maximize preview', 'முன்னோட்டத்தைப் பெரிதாக்கு'),
                    onPressed: () {
                      setState(() => maximized = !maximized);
                    },
                    icon: Icon(
                      maximized ? Icons.fullscreen_exit : Icons.fullscreen,
                    ),
                  ),
                  IconButton(
                    tooltip: t('Close preview', 'முன்னோட்டத்தை மூடு'),
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: StudioLivePreview(
                  controller: widget.controller,
                  interactive: true,
                  showScreenPicker: true,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
