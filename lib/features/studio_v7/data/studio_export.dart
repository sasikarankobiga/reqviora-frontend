import 'dart:convert';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import '../domain/studio_state.dart';

class StudioExportPackage {
  const StudioExportPackage(this.bytes, this.fileNames);
  final List<int> bytes;
  final List<String> fileNames;
}

/// Generates a clearly labelled, non-approved working-draft export.
/// Official revision approval/exports must come from authorized backend APIs.
StudioExportPackage buildStudioDraftZip(StudioDraft d, String projectId) {
  String bullets(Iterable<String> values) =>
      values.isEmpty
          ? '_None confirmed_'
          : values.map((v) => '- $v').join('\n');
  final routes = d.rules.map((r) {
    final from =
        d.screens
            .where((s) => s.id == r.screenId)
            .map((s) => s.name)
            .firstOrNull ??
        r.screenId;
    final to =
        d.screens
            .where((s) => s.id == r.target)
            .map((s) => s.name)
            .firstOrNull ??
        r.target;
    return '- $from: ${r.source} → ${r.action == 'Navigate'
        ? to
        : r.action == 'Popup'
        ? "Popup: ${r.message}"
        : '${r.action} ${r.target} ${r.message}'}';
  });
  final docs = <String, String>{
    'README.md':
        '# ${d.name} · REQVIORA Second Brain\n\n**WORKING DRAFT — NOT APPROVED**\n\nThis is a UI/UX design handoff package, not runnable customer app or server code.\n\nCategory: ${d.category}\nTarget: ${d.target}\nWeb framework preference: ${d.webStack}\n',
    'project-overview.md': '# Overview\n\nName: ${d.name}\n\n${d.idea}\n',
    'goals-and-success-criteria.md':
        '# Goals\n\n${d.idea}\n\n## Success criteria\n\nTo be confirmed by the project owner.\n',
    'audience-and-roles.md':
        '# Audience\n\n${d.audience}\n\n## User roles\n\nConfirm role permissions during implementation.\n',
    'scope-and-constraints.md':
        '# Scope\n\nUI/UX blueprint for ${d.target}.\n\nBackend creation unavailable in this design workflow.\n',
    'feature-catalog.md':
        '# Features by screen\n\n${d.screens.map((s) => '## ${s.name}\n${bullets(s.features)}').join('\n\n')}\n',
    'business-rules-and-acceptance.md':
        '# Business rules & acceptance\n\nUI behavior mockups. Business transactions require a separate implementation and approval.\n',
    'screen-specifications.md':
        '# Screen specifications\n\n${d.screens.map((s) => '## ${s.name} (${s.id})\nFeatures:\n${bullets(s.features)}\n\nElements:\n${bullets(s.elements)}').join('\n\n')}\n',
    'feature-screen-mapping.md':
        '# Feature ↔ Screen mapping\n\n${d.screens.expand((s) => s.features.map((f) => '- $f → ${s.name}')).join('\n')}\n',
    'navigation-and-journeys.md':
        '# Navigation & journeys\n\n${bullets(routes)}\n',
    'design-tokens.md':
        '# Design tokens\n\nPalette: ${d.palette}\nPrimary: #${(d.primaryColor & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}\nAccent: #${(d.accentColor & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}\nBackground: #${(d.backgroundColor & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}\nSurface color: ${d.surfaceColor}\nText color: ${d.textColor}\nBorder: ${d.borderColor}\nGradient: ${d.gradientEnabled} / ${d.gradientEnd} / ${d.gradientAngle} degrees\nTypography: ${d.font}\nDensity: ${d.density}\nSurface: ${d.surface}\nDark: ${d.dark}\n',
    'components-and-layout.md':
        '# Components and layout\n\nBase pack: ${d.componentPack}\n\n${d.overrides.entries.map((e) => '- ${e.key}: ${e.value}').join('\n')}\n\n## Per-screen layout\n\n${d.screens.map((s) => '### ${s.name}\n${bullets(s.elements)}').join('\n')}\n',
    'interactions-and-states.md':
        '# Interactions & states\n\n${bullets(routes)}\n\nStandard preview states: initial, loading, success, empty, error, permission denied.\n',
    'accessibility-requirements.md':
        '# Accessibility\n\nProvide logical reading order, text labels, keyboard navigation, color contrast checks, responsive layouts and readable error states. Verify final implementation.\n',
    'decision-register.md':
        '# Decision register\n\nPlatform: ${d.target}\nWeb technology preference: ${d.webStack}\nTheme: ${d.palette}\nComponent pack: ${d.componentPack}\n',
    'open-questions.md':
        '# Open questions\n\n- Which customer backend will execute planned transactions?\n- Are login and payment permissions confirmed?\n- Which business rules need sign-off?\n- Is real AI generation enabled and consented?\n',
    'validation-report.md':
        '# Local UI design validation\n\n${d.validate().isEmpty ? 'No blocking issues found by the local draft UI validator. This is NOT official backend validation.' : bullets(d.validate())}\n',
    'implementation-checklist.md':
        '# Implementation checklist\n\n- [ ] Confirm product owner requirements\n- [ ] Review screen coverage and user permissions\n- [ ] Build real frontend and customer backend separately\n- [ ] Implement navigation and error states\n- [ ] Test accessibility and devices\n- [ ] Complete server-side validation/approval\n',
    'project.json': const JsonEncoder.withIndent('  ').convert({
      'projectId': projectId,
      'status': 'working-draft-unapproved',
      'schemaVersion': d.toJson()['schemaVersion'],
      'data': d.toJson(),
    }),
  };
  docs['editable-component-properties.json'] = const JsonEncoder.withIndent(
    '  ',
  ).convert({
    'status': 'working-draft-unapproved',
    'screens':
        d.screens
            .map(
              (screen) => {
                'screenId': screen.id,
                'screenName': screen.name,
                'elements': screen.elements,
                'properties': screen.properties,
              },
            )
            .toList(),
    'componentPack': d.componentPack,
    'overrides': d.overrides,
    'navigationPlacement': d.navigationPlacement,
    'headingFontSize': d.headingFontSize,
    'bodyFontSize': d.bodyFontSize,
    'fontWeight': d.fontWeight,
    'textAlign': d.textAlign,
    'lineSpacing': d.lineSpacing,
  });

  final assetWarnings = <String>[];
  final archive = Archive();
  final entries = <Map<String, dynamic>>[];
  for (final entry in docs.entries) {
    final bytes = utf8.encode(entry.value);
    entries.add({
      'file': entry.key,
      'sizeBytes': bytes.length,
      'sha256': sha256.convert(bytes).toString(),
    });
    archive.addFile(ArchiveFile(entry.key, bytes.length, bytes));
  }
  // Package uploaded image bytes as files as well as structured references.
  final assetData = <String, String>{};
  if (d.logoData != null) assetData['logo'] = d.logoData!;
  for (var i = 0; i < d.assets.length; i++) {
    final encoded = d.assets[i]['data'];
    if (encoded != null) assetData['image-${i + 1}'] = encoded;
  }
  for (final asset in assetData.entries) {
    try {
      final prefix = asset.value.split('base64,').first;
      final ext =
          prefix.contains('image/jpeg')
              ? 'jpg'
              : prefix.contains('image/webp')
              ? 'webp'
              : 'png';
      final file = 'assets/${asset.key}.$ext';
      final raw = base64Decode(asset.value.split('base64,').last);
      if (raw.isEmpty) {
        throw const FormatException('Empty image asset');
      }
      entries.add({
        'file': file,
        'sizeBytes': raw.length,
        'sha256': sha256.convert(raw).toString(),
      });
      archive.addFile(ArchiveFile(file, raw.length, raw));
    } on FormatException {
      assetWarnings.add(
        '${asset.key}: invalid or empty image data; asset file omitted.',
      );
    }
  }
  final manifest = utf8.encode(
    const JsonEncoder.withIndent('  ').convert({
      'status': 'WORKING_DRAFT_UNAPPROVED',
      'generator': 'REQVIORA Flutter Studio V8',
      'generatedAt': DateTime.now().toUtc().toIso8601String(),
      'projectId': projectId,
      'projectName': d.name,
      'artifactCount': entries.length,
      'artifacts': entries,
      'assetWarnings': assetWarnings,
      'warning':
          'This is not a backend-approved revision. Review and approve in a verified server workflow.',
    }),
  );
  archive.addFile(ArchiveFile('manifest.json', manifest.length, manifest));
  return StudioExportPackage(ZipEncoder().encode(archive), [
    ...entries.map((e) => e['file'] as String),
    'manifest.json',
  ]);
}
