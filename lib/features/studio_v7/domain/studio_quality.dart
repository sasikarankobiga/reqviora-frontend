import 'dart:math' as math;
import 'studio_state.dart';

/// Local design lint, not a substitute for server-side validation or WCAG testing.
class StudioQualityFinding {
  const StudioQualityFinding(this.message, {required this.category, this.blocking = false, this.screenId});
  final String message;
  final String category;
  final bool blocking;
  final String? screenId;
}

class StudioQualityReport {
  const StudioQualityReport(this.findings);
  final List<StudioQualityFinding> findings;
  int get blocking => findings.where((f) => f.blocking).length;
  int get advisories => findings.where((f) => !f.blocking).length;
  int get score => (100 - blocking * 15 - advisories * 5).clamp(0, 100).toInt();
}

class StudioQuality {
  static double _channel(int channel) {
    final s = channel / 255;
    return s <= 0.04045 ? s / 12.92 : math.pow((s + 0.055) / 1.055, 2.4).toDouble();
  }

  static double contrast(int foreground, int background) {
    double luminance(int color) => 0.2126 * _channel((color >> 16) & 255) +
        0.7152 * _channel((color >> 8) & 255) +
        0.0722 * _channel(color & 255);
    final a = luminance(foreground);
    final b = luminance(background);
    return (math.max(a,b) + 0.05) / (math.min(a,b) + 0.05);
  }

  static StudioQualityReport evaluate(StudioDraft draft) {
    final findings = <StudioQualityFinding>[];
    for (final issue in draft.validate()) {
      findings.add(StudioQualityFinding(issue, category: 'Coverage', blocking: true));
    }
    final names = <String>{};
    for (final screen in draft.screens) {
      final normalized = screen.name.toLowerCase().trim();
      if (!names.add(normalized)) {
        findings.add(StudioQualityFinding('Duplicate screen name: ${screen.name}',
            category: 'Navigation', screenId: screen.id));
      }
      if (screen.elements.length > 12) {
        findings.add(StudioQualityFinding('${screen.name} has ${screen.elements.length} elements. Check hierarchy and scrolling.',
          category: 'Layout', screenId: screen.id));
      }
      final labels = <String>{};
      for (final element in screen.elements) {
        if (!labels.add(element)) {
          findings.add(StudioQualityFinding('Duplicate element label "$element" in ${screen.name}. Rename it for reliable editing.',
            category: 'Layers', screenId: screen.id));
        }
        final properties = screen.properties[element] ?? <String,dynamic>{};
        final width = (properties['width'] as num?)?.toDouble() ?? 100;
        if (width < 48) {
          findings.add(StudioQualityFinding('$element in ${screen.name} is narrow. Check tap targets on mobile.',
            category: 'Accessibility', screenId: screen.id));
        }
      }
    }
    if (draft.screens.length > 1) {
      final reached = <String>{draft.screens.first.id};
      bool added = true;
      while (added) {
        added = false;
        for (final r in draft.rules.where((r) => r.action == 'Navigate')) {
          if (reached.contains(r.screenId) && !reached.contains(r.target)) {
            reached.add(r.target);
            added = true;
          }
        }
      }
      for (final s in draft.screens.where((s) => !reached.contains(s.id))) {
        findings.add(StudioQualityFinding('${s.name} is unreachable from the first screen through configured navigation.',
          category: 'Navigation', screenId: s.id));
      }
    }
    // White button text is used in the current renderer for the primary button.
    if (contrast(0xFFFFFFFF, draft.primaryColor) < 4.5) {
      findings.add(const StudioQualityFinding('Primary button color has less than 4.5:1 contrast with white text. Darken it or choose another palette.',
        category: 'Color contrast'));
    }
    if (draft.logoData == null) {
      findings.add(const StudioQualityFinding('Brand logo not selected. Placeholder will be used.', category: 'Brand'));
    }
    if (draft.screens.any((s) => !s.generated)) {
      findings.add(const StudioQualityFinding('Some screens have not been generated in the design workspace yet.', category: 'Design'));
    }
    return StudioQualityReport(findings);
  }
}
