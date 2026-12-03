import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';

const _stepNames = [
  'Identity &\nAudience',
  'Screens, Features\n& Prototype',
  'Navigation',
  'Theme &\nBrand',
  'Components &\nLayout',
  'Interactions &\nStates',
  'AI UI Design\nWorkspace',
  'Review &\nExport',
];

class StudioStepperV9 extends StatelessWidget {
  const StudioStepperV9({super.key, required this.projectId,
    required this.step, required this.draft});
  final String projectId;
  final int step;
  final StudioDraft draft;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.fromLTRB(22, 15, 22, 0),
    padding: const EdgeInsets.fromLTRB(18, 17, 18, 16),
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFF5F0FF), Colors.white]),
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: const Color(0xFFE9E2F7))),
    child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      const SizedBox(width: 205, child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('8-Step Guided Builder', style: TextStyle(
            fontSize: 16, fontWeight: FontWeight.w900, color: ink)),
          SizedBox(height: 5),
          Text('From a simple idea to a complete UI/UX blueprint.',
            style: TextStyle(fontSize: 11, color: muted, height: 1.35)),
        ],
      )),
      const SizedBox(width: 12),
      Expanded(child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (int i = 1; i <= 8; i++) ...[
            InkWell(
              onTap: () => context.go('/projects/$projectId/studio/$i'),
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(width: 117, child: Column(children: [
                CircleAvatar(radius: 17,
                  backgroundColor: i == step ? violet
                    : i < step ? const Color(0xFF7D50DC)
                    : Colors.white,
                  child: i < step
                    ? const Icon(Icons.check, size: 17, color: Colors.white)
                    : Text('$i', style: TextStyle(
                      color: i == step ? Colors.white : ink,
                      fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 8),
                Text(_stepNames[i-1], textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 10.5, height: 1.2,
                    color: i == step ? violet : ink,
                    fontWeight: i == step ? FontWeight.w900 : FontWeight.w600)),
              ])),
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
