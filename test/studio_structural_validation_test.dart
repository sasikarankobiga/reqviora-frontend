import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_models.dart';

StudioDraft validDraft() {
  return StudioDraft()
    ..name = 'Library'
    ..idea = 'Find and borrow books.'
    ..audiences.add('Students')
    ..screens.add(
      StudioScreen(
        id: 'home',
        name: 'Home',
        features: ['Search books'],
        elements: ['Search', 'Button'],
      ),
    );
}

void main() {
  test('Valid existing draft continues to pass', () {
    expect(validDraft().validate(), isEmpty);
  });

  test('Detects duplicate screen identities', () {
    final draft = validDraft();

    draft.screens.add(
      StudioScreen(id: 'home', name: 'Duplicate', features: ['Browse']),
    );

    expect(draft.validate().join('\n'), contains('Duplicate screen identity'));
  });

  test('Detects empty screen identity and name', () {
    final draft = validDraft();
    draft.screens.single.id = ' ';
    draft.screens.single.name = '';

    final result = draft.validate().join('\n');

    expect(result, contains('no valid identity'));
    expect(result, contains('needs a name'));
  });

  test('Detects empty and duplicate features', () {
    final draft = validDraft();

    draft.screens.single.features.addAll(['', ' search BOOKS ']);

    final result = draft.validate().join('\n');

    expect(result, contains('Empty feature'));
    expect(result, contains('Duplicate feature'));
  });

  test('Detects empty and duplicate components', () {
    final draft = validDraft();

    draft.screens.single.elements.addAll([' ', 'Button']);

    final result = draft.validate().join('\n');

    expect(result, contains('Empty component'));
    expect(result, contains('Duplicate component'));
  });

  test('Detects orphaned interaction source', () {
    final draft = validDraft();

    draft.rules.add(
      StudioRule(
        screenId: 'home',
        source: 'Deleted button',
        action: 'Popup',
        message: 'Hello',
      ),
    );

    expect(
      draft.validate().join('\n'),
      contains('Interaction source is missing'),
    );
  });

  test('Existing feature-linked interactions remain supported', () {
    final draft = validDraft();

    draft.rules.add(
      StudioRule(
        screenId: 'home',
        source: 'Search books',
        action: 'Popup',
        message: 'Search',
      ),
    );

    expect(draft.validate(), isEmpty);
  });

  for (final action in ['Show / hide', 'Enable / disable']) {
    test('$action rejects missing explicit targets on the source screen', () {
      final draft = validDraft();
      final rule = StudioRule(
        screenId: 'home', source: 'Button', action: action,
        target: 'Deleted component',
      );
      draft.rules.add(rule);
      expect(draft.validate().join('\n'), contains('Behavior target is missing'));
      rule.target = 'Search';
      expect(draft.validate(), isEmpty);
      rule.target = 'Search books';
      expect(draft.validate(), isEmpty);
      rule.target = '';
      expect(draft.validate(), isEmpty);
    });
  }

  test('Existing component-linked interactions remain supported', () {
    final draft = validDraft();

    draft.rules.add(
      StudioRule(
        screenId: 'home',
        source: 'Button',
        action: 'Popup',
        message: 'Continue',
      ),
    );

    expect(draft.validate(), isEmpty);
  });
}
