import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_suggestions.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_live_preview.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  test('Original eight stages retained in correct order', () {
    expect(studioSteps.length, 8);
    expect(studioSteps[0], 'Identity & audience');
    expect(studioSteps[1], 'Screens & features');
    expect(studioSteps[2], 'Theme');
    expect(studioSteps[3], 'Logo & brand assets');
    expect(studioSteps[4], 'Components & navigation');
    expect(studioSteps[7], 'Review & export');
  });

  test('Template wording is scoped to the workflow', () {
    expect(templateDescriptions['Starter'], contains('primary workflow'));
    expect(templateDescriptions['Standard'], contains('regular application'));
    expect(templateDescriptions['Complete'], contains('extended workflows'));
  });

  test('Audience selections and preview settings survive serialization', () {
    final d = StudioDraft()..name='Homework Planner'..idea='Teachers assign work';
    d.audiences.addAll(['Students','Teachers']);
    d.audience = d.audiences.join(', ');
    d.font = 'Serif';
    d.previewState='Loading';
    d.previewDevice='Desktop';
    d.headingFontSize=24;
    d.bodyFontSize=14;
    d.logoPreset='Globe';
    d.screens.add(StudioScreen(id:'first',name:'Assignments',features:['Work list']));
    d.selectedScreenId='first';
    final v=StudioDraft.fromJson(d.toJson());
    expect(v.audiences,['Students','Teachers']);
    expect(v.selectedScreenId,'first');
    expect(v.previewState,'Loading');
    expect(v.previewDevice,'Desktop');
    expect(v.font,'Serif');
    expect(v.headingFontSize,24);
    expect(v.logoPreset,'Globe');
  });

  test('Existing seven-stage drafts remap only progress, not content', () {
    final original=StudioDraft()..name='Existing project'..idea='Custom workflow';
    original.screens.add(StudioScreen(id:'s1',name:'Custom screen',features:['Custom feature']));
    final json=original.toJson();
    json['schemaVersion']='studio-v8.0';
    json['highestStep']=7;
    final restored=StudioDraft.fromJson(json);
    expect(restored.highestStep,8);
    expect(restored.screens.single.name,'Custom screen');
    expect(restored.screens.single.features,['Custom feature']);
  });

  test('Suggestions respond to actual project text', () {
    final a=StudioDraft()..name='Appointment booking'..category='Other';
    final b=StudioDraft()..name='Community chat'..category='Other';
    expect(suggestScreensForDraft(a),contains('Booking confirmation'));
    expect(suggestScreensForDraft(b),contains('Conversations'));
    expect(suggestScreensForDraft(a),isNot(suggestScreensForDraft(b)));
  });

  testWidgets('Preview shows selected screen and state, not a sample screen', (tester) async {
    final d=StudioDraft()..name='My Planner'..previewState='Empty';
    final screen=StudioScreen(id:'one',name:'Task Overview',features:['Task list']);
    d.screens.add(screen);
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:PreviewPhone(draft:d,screen:screen))));
    expect(find.text('Task Overview'),findsOneWidget);
    expect(find.text('No results available'),findsOneWidget);
    expect(find.text('My Planner'),findsWidgets);
  });

  testWidgets('Fixed preview has no redundant controls and keeps selected state', (tester) async {
    final c=StudioController('test-local');
    c.draft.screens.add(StudioScreen(id:'test-screen',name:'Test screen',features:['Search']));
    c.draft.selectedScreenId='test-screen';
    c.draft.previewState='Success';
    await tester.pumpWidget(MaterialApp(home:Scaffold(body:SizedBox(width:320,height:560,child:StudioLivePreview(controller:c)))));
    expect(find.byTooltip('Maximize preview'),findsNothing);
    expect(find.text('Test screen'),findsOneWidget);
    expect(c.draft.selectedScreenId,'test-screen');
    expect(c.draft.previewState,'Success');
  });
}
