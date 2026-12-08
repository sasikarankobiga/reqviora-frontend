import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_builder_labels.dart';

class StudioStepperV9 extends StatefulWidget {
  const StudioStepperV9({super.key, required this.projectId,
    required this.step, required this.draft});
  final String projectId;
  final int step;
  final StudioDraft draft;

  @override
  State<StudioStepperV9> createState() => _StudioStepperV9State();
}

class _StudioStepperV9State extends State<StudioStepperV9> {
  final _activeStep = GlobalKey();

  void _revealActiveStep() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final active = _activeStep.currentContext;
      if (active != null) {
        Scrollable.ensureVisible(active, alignment: 0.5);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _revealActiveStep();
  }

  @override
  void didUpdateWidget(covariant StudioStepperV9 oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step ||
        oldWidget.projectId != widget.projectId) {
      _revealActiveStep();
    }
  }

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(22, 15, 22, 0),
    padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFF5F0FF), Colors.white]),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFE9E2F7))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      if (MediaQuery.sizeOf(context).width >= 850) SizedBox(width: 205, child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(studioBuilderLabel(context, '8-Step Guided Builder'), style: const TextStyle(
            fontSize: 16, fontWeight: FontWeight.w900, color: ink)),
          const SizedBox(height: 5),
          Text(studioBuilderLabel(context, 'From a simple idea to a complete UI/UX blueprint.'),
            style: const TextStyle(fontSize: 11, color: muted, height: 1.35)),
        ],
      )),
      const SizedBox(width: 12),
      Expanded(child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (int i = 1; i <= 8; i++) ...[
            Semantics(
              key: i == widget.step ? _activeStep : null,
              button: true,
              selected: i == widget.step,
              label: '$i. ${studioStepLabel(context, i)}',
              excludeSemantics: true,
              onTap: () => context.go('/projects/${widget.projectId}/studio/$i'),
              child: InkWell(
              key: ValueKey('studio-step-$i'),
              onTap: () => context.go('/projects/${widget.projectId}/studio/$i'),
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 117, child: Column(children: [
                CircleAvatar(radius: 17,
                  backgroundColor: i == widget.step ? violet
                    : i < widget.draft.highestStep ? const Color(0xFF7D50DC)
                    : Colors.white,
                  child: i != widget.step && i < widget.draft.highestStep
                    ? const Icon(Icons.check, size: 17, color: Colors.white)
                    : Text('$i', style: TextStyle(
                      color: i == widget.step ? Colors.white : ink,
                      fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 8),
                Text(studioStepLabel(context, i), textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, height: 1.2,
                    color: i == widget.step ? violet : ink,
                    fontWeight: i == widget.step ? FontWeight.w900 : FontWeight.w600)),
              ])),
              ),
            ),
            if (i < 8) Container(
              width: 17, height: 1, margin: const EdgeInsets.only(top: 16),
              color: const Color(0xFFBBB4D3)),
          ],
        ]),
      )),
    ]),
  );
}
