import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_models.dart';

void main() {
  test('eight-step stage list is preserved', () {
    expect(studioSteps.length, 8);
    expect(studioSteps[0], 'Identity & audience');
    expect(studioSteps.last, 'Review & export');
  });

  test('selected project targets survive serialization', () {
    final draft = StudioDraft()
      ..name = 'Booking Project'
      ..target = 'Web';
    draft.targets..clear()..addAll(['Web','Mobile']);
    draft.audiences.addAll(['Customers','Managers']);
    draft.screens.add(StudioScreen(id:'s1',name:'Home',features:['Search']));
    final restored = StudioDraft.fromJson(draft.toJson());
    expect(restored.targets, ['Web','Mobile']);
    expect(restored.audiences.length, 2);
    expect(restored.screens.single.features, ['Search']);
  });
}
