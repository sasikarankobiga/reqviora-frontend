import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import 'studio_behavior_preview.dart';

class StudioLivePreview extends StatefulWidget {
  const StudioLivePreview({
    super.key,
    required this.controller,
    this.compact = false,
    this.interactive = false,
    this.showScreenPicker = false,
  });
  final StudioController controller;
  final bool compact, interactive, showScreenPicker;
  static const devices = ['Mobile', 'Tablet', 'Web', 'Desktop'];
  static const states = [
    'Default',
    'Loading',
    'Success',
    'Error',
    'Empty',
    'Disabled',
  ];
  @override
  State<StudioLivePreview> createState() => _StudioLivePreviewState();
}

class _StudioLivePreviewState extends State<StudioLivePreview> {
  final simulation = StudioBehaviorPreview();
  String? previewScreenId, previewDevice;
  StudioDraft? _simulationDraft;
  int? _simulationRevision;

  final List<String> _previewHistory = [];

  void _navigatePreview(StudioDraft draft, String? current, String? next) {
    if (!mounted ||
        next == null ||
        current == next ||
        !draft.screens.any((screen) => screen.id == next)) {
      return;
    }

    setState(() {
      if (current != null &&
          draft.screens.any((screen) => screen.id == current)) {
        _previewHistory.add(current);
      }

      if (_previewHistory.length > 100) {
        _previewHistory.removeAt(0);
      }

      previewScreenId = next;
    });
  }

  void _backPreview(StudioDraft draft) {
    setState(() {
      while (_previewHistory.isNotEmpty) {
        final id = _previewHistory.removeLast();

        if (draft.screens.any((screen) => screen.id == id)) {
          previewScreenId = id;
          return;
        }
      }
    });
  }

  void _resetPreview() {
    setState(() {
      _previewHistory.clear();
      previewScreenId = null;
      simulation.reset();
    });
  }

  @override
  void didUpdateWidget(covariant StudioLivePreview oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (!identical(oldWidget.controller, widget.controller)) {
      _previewHistory.clear();
      previewScreenId = null;
      previewDevice = null;
      _simulationDraft = null;
      _simulationRevision = null;
      simulation.reset();
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) {
      String t(String en, String ta) => uiText(context, en, ta);
      final d = widget.controller.draft;
      final selected =
          d.screens.any((screen) => screen.id == previewScreenId)
              ? previewScreenId
              : d.selectedScreenId;
      final screen =
          d.screens.where((s) => s.id == selected).firstOrNull ??
          d.screens.firstOrNull;
      final configured = d.screenStates[screen?.id] ?? 'Default';
      if (!identical(_simulationDraft, d) ||
          _simulationRevision != widget.controller.localRevision) {
        simulation.reset();
        _simulationDraft = d;
        _simulationRevision = widget.controller.localRevision;
      }
      final state =
          widget.interactive
              ? (simulation.states[screen?.id] ?? configured)
              : 'Default';
      final preferredDevice = previewDevice ?? d.previewDevice;
      final device =
          StudioLivePreview.devices.contains(preferredDevice)
              ? preferredDevice
              : StudioLivePreview.devices.contains(d.target)
              ? d.target
              : 'Mobile';
      final phone = Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: PreviewPhone(
            draft: d,
            screen: screen,
            device: device,
            wide: device != 'Mobile',
            state: state,
            onNavigate:
                widget.interactive
                    ? (id) => _navigatePreview(d, screen?.id, id)
                    : null,
            hiddenElements: simulation.hidden[screen?.id] ?? const <String>{},
            disabledElements:
                simulation.disabled[screen?.id] ?? const <String>{},
            onElementTap:
                !widget.interactive || screen == null
                    ? null
                    : (element) => simulation.run(
                      context,
                      d,
                      screen,
                      element,
                      onNavigate: (id) {
                        if (d.screens.any((s) => s.id == id)) {
                          _navigatePreview(d, screen.id, id);
                        }
                      },
                      onChanged: () => setState(() {}),
                    ),
          ),
        ),
      );
      return studioCard(
        padding: const EdgeInsets.all(10),
        child:
            widget.showScreenPicker
                ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(t(
                      'Preview uses your current project draft. Interactions are simulated.',
                      'முன்னோட்டம் தற்போதைய திட்ட வரைவைப் பயன்படுத்துகிறது. ஊடாடல்கள் உருவகப்படுத்தப்படுகின்றன.',
                    )),
                    DropdownButton<String>(
                      key: const ValueKey('studio-preview-device'),
                      isExpanded: true,
                      value:
                          StudioLivePreview.devices.contains(device)
                              ? device
                              : 'Mobile',
                      items: [
                        for (final option in StudioLivePreview.devices)
                          DropdownMenuItem(
                            value: option,
                            child: Text(t(option, switch (option) {
                              'Mobile' => 'கையடக்கச் சாதனம்',
                              'Tablet' => 'டேப்லெட்',
                              'Web' => 'இணையம்',
                              'Desktop' => 'கணினி',
                              _ => option,
                            })),
                          ),
                      ],
                      onChanged:
                          (value) => setState(() => previewDevice = value),
                    ),
                    if (d.screens.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(t(
                          'No screens selected yet. Choose screens in Step 2.',
                          'திரைகள் இன்னும் தேர்ந்தெடுக்கப்படவில்லை. படி 2 இல் திரைகளைத் தேர்ந்தெடுக்கவும்.',
                        )),
                      )
                    else
                      DropdownButton<String>(
                        key: const ValueKey('studio-preview-screen'),
                        isExpanded: true,
                        value: screen?.id,
                        items: [
                          for (final s in d.screens)
                            DropdownMenuItem(
                              value: s.id,
                              child: Text(
                                s.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (id) => _navigatePreview(d, screen?.id, id),
                      ),

                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          key: const ValueKey('studio-preview-back'),
                          onPressed:
                              _previewHistory.any(
                                    (id) =>
                                        d.screens.any((item) => item.id == id),
                                  )
                                  ? () => _backPreview(d)
                                  : null,
                          icon: const Icon(Icons.arrow_back),
                          label: Text(t('Back', 'பின்னால்')),
                        ),
                        TextButton.icon(
                          key: const ValueKey('studio-preview-reset'),
                          onPressed: _resetPreview,
                          icon: const Icon(Icons.restart_alt),
                          label: Text(t('Reset preview', 'முன்னோட்டத்தை மீட்டமை')),
                        ),
                      ],
                    ),
                    phone,
                  ],
                )
                : phone,
      );
    },
  );
}
