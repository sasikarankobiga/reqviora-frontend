import 'studio_state.dart';

String buildStitchDesignContext(
  StudioDraft draft,
  List<String> confirmedRequirements,
  String instructions,
) {
  String hex(int value) =>
      '#${(value & 0xffffff).toRadixString(16).padLeft(6, '0')}';

  String optionalColor(int? value) => value == null ? 'Default' : hex(value);

  final screens = draft.screens
      .map((screen) => '${screen.name}: ${screen.features.join(", ")}')
      .join('; ');

  final audience =
      draft.audiences.isEmpty ? draft.audience : draft.audiences.join(', ');

  final gradient =
      draft.gradientEnabled
          ? '${hex(draft.gradientEnd)}, ${draft.gradientAngle} degrees'
          : 'Disabled';

  return 'Project: ${draft.name}\n'
      'Category: ${draft.category}\n'
      'Confirmed requirements:\n${confirmedRequirements.join("\n")}\n'
      'Selected kit screens and features: $screens\n'
      'Audience: $audience\n'
      'Theme: ${draft.dark ? "dark" : "light"}\n'
      'Primary: ${hex(draft.primaryColor)}\n'
      'Accent: ${hex(draft.accentColor)}\n'
      'Background: ${hex(draft.backgroundColor)}\n'
      'Surface color: ${optionalColor(draft.surfaceColor)}\n'
      'Text color: ${optionalColor(draft.textColor)}\n'
      'Border color: ${hex(draft.borderColor)}\n'
      'Gradient: $gradient\n'
      'Typography: ${draft.font}\n'
      'Heading size: ${draft.headingFontSize}\n'
      'Body size: ${draft.bodyFontSize}\n'
      'Font weight: ${draft.fontWeight}\n'
      'Text alignment: ${draft.textAlign}\n'
      'Line spacing: ${draft.lineSpacing}\n'
      'Density: ${draft.density}\n'
      'Surface style: ${draft.surface}\n'
      'Navigation placement: ${draft.navigationPlacement}\n'
      'Component pack: ${draft.componentPack}\n'
      'Instructions: ${instructions.trim()}';
}
