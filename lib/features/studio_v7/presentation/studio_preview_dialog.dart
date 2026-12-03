import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import 'studio_live_preview.dart';

/// Same cumulative project draft on every step; no preview-only draft is saved.
Future<void> showStudioPreview(BuildContext context, StudioController controller, int step) async {
  await showDialog<void>(context: context, builder: (ctx) => AlertDialog(
    title: Text('Live preview · Step ${step.clamp(1, 8)} of 8'),
    content: SizedBox(width: 620, child: SingleChildScrollView(
      child: StudioLivePreview(controller: controller, interactive: true, showScreenPicker: true),
    )),
    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
  ));
}
