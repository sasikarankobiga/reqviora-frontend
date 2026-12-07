import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_stitch_context.dart';

void main() {
  test('Includes confirmed requirements and selected screen features', () {
    final draft = StudioDraft()..name = 'Library';

    draft.screens.add(
      StudioScreen(
        id: 'home',
        name: 'Home',
        features: ['Search books', 'Borrow books'],
      ),
    );

    final result = buildStitchDesignContext(draft, [
      'Readers can search the catalogue',
    ], 'Design a simple dashboard');

    expect(result, contains('Project: Library'));
    expect(result, contains('Readers can search the catalogue'));
    expect(result, contains('Home: Search books, Borrow books'));
    expect(result, contains('Design a simple dashboard'));
  });

  test('Preserves configured typography and navigation preferences', () {
    final draft =
        StudioDraft()
          ..font = 'Roboto'
          ..headingFontSize = 24
          ..bodyFontSize = 14
          ..fontWeight = 'Bold'
          ..textAlign = 'Center'
          ..lineSpacing = 1.5
          ..navigationPlacement = 'Sidebar';

    final result = buildStitchDesignContext(draft, [], '');

    expect(result, contains('Typography: Roboto'));
    expect(result, contains('Heading size: 24'));
    expect(result, contains('Body size: 14'));
    expect(result, contains('Font weight: Bold'));
    expect(result, contains('Text alignment: Center'));
    expect(result, contains('Line spacing: 1.5'));
    expect(result, contains('Navigation placement: Sidebar'));
  });

  test('Includes configured colors and gradient', () {
    final draft =
        StudioDraft()
          ..primaryColor = 0xFF112233
          ..surfaceColor = 0xFF445566
          ..textColor = 0xFF778899
          ..gradientEnabled = true
          ..gradientEnd = 0xFFAABBCC
          ..gradientAngle = 45;

    final result = buildStitchDesignContext(draft, [], '');

    expect(result, contains('Primary: #112233'));
    expect(result, contains('Surface color: #445566'));
    expect(result, contains('Text color: #778899'));
    expect(result, contains('Gradient: #aabbcc, 45'));
  });

  test('Uses default colors and disabled gradient honestly', () {
    final result = buildStitchDesignContext(StudioDraft(), [], '');

    expect(result, contains('Surface color: Default'));
    expect(result, contains('Text color: Default'));
    expect(result, contains('Gradient: Disabled'));
  });

  test('Preserves legacy audience and trims design instructions', () {
    final draft = StudioDraft()..audience = 'Students';

    final result = buildStitchDesignContext(draft, [], '  Design dashboard  ');

    expect(result, contains('Audience: Students'));
    expect(result, endsWith('Instructions: Design dashboard'));
  });

  test('Does not include raw private sources or asset bytes', () {
    final draft =
        StudioDraft()
          ..voiceTranscript = 'PRIVATE_VOICE_MARKER'
          ..typedBrief = 'PRIVATE_BRIEF_MARKER'
          ..logoData = 'PRIVATE_LOGO_MARKER';

    draft.sourceTexts['document'] = 'PRIVATE_DOCUMENT_MARKER';

    draft.assets.add({'name': 'image', 'data': 'PRIVATE_IMAGE_MARKER'});

    final result = buildStitchDesignContext(draft, [
      'Confirmed requirement',
    ], 'Design screen');

    expect(result, contains('Confirmed requirement'));
    expect(result, isNot(contains('PRIVATE_')));
  });
}
