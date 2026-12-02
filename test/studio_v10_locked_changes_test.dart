import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_layout_seed.dart';
import 'package:reqviora_frontend/features/studio_v7/data/studio_source_text.dart';
import 'package:reqviora_frontend/features/workspace/domain/source_picker.dart';
void main(){
 test('V10 additions survive a JSON roundtrip without discarding legacy project fields',(){
  final d=StudioDraft()..name='Test project'..idea='Original purpose'..gradientEnabled=true..gradientAngle=135..surfaceColor=0xFF010203..textColor=0xFFFFFFFF..typedBrief='Typed input'..voiceTranscript='Voice transcript';
  d.audiences.add('Readers');d.framePositions['a']=[12.5,88.0];d.customPacks['Aurora']={'Button':'Outline'};d.sourceTexts['brief.txt']='Document content';d.screenStates['a']='Loading';
  d.screens.add(StudioScreen(id:'a',name:'Home',features:['Search bar','Continue button']));
  d.screens.add(StudioScreen(id:'b',name:'Details',features:['Header']));
  d.rules.add(StudioRule(screenId:'a',source:'Continue button',target:'b'));
  final restored=StudioDraft.fromJson(Map<String,dynamic>.from(jsonDecode(jsonEncode(d.toJson())) as Map));
  expect(restored.name,d.name);expect(restored.framePositions['a'],[12.5,88.0]);expect(restored.customPacks['Aurora']!['Button'],'Outline');expect(restored.gradientAngle,135);expect(restored.gradientEnabled,isTrue);expect(restored.voiceTranscript,'Voice transcript');expect(restored.sourceTexts['brief.txt'],'Document content');expect(restored.rules.single.target,'b');expect(restored.screenStates['a'],'Loading');expect(restored.audiences,['Readers']);
 });
 test('Feature labels are stable for navigation and seeded components',(){
  final s=StudioScreen(id:'a',name:'Custom page',features:['Email field','Sign in button','Search bar']);seedStudioLayout(s);
  expect(s.elements,s.features);expect(s.properties['Sign in button']!['kind'],'Button');expect(s.properties['Email field']!['kind'],'Input');expect(s.generated,isTrue);
 });
 test('duplicate route validation identifies ambiguous click behavior',(){final d=StudioDraft();d.screens.addAll([StudioScreen(id:'a',name:'A'),StudioScreen(id:'b',name:'B')]);d.rules.addAll([StudioRule(screenId:'a',source:'Button',target:'b'),StudioRule(screenId:'a',source:'Button',target:'b')]);expect(d.validate().any((v)=>v.contains('Duplicate')),isTrue);});
 test('TXT document source is actual text; unsupported PDF extraction returns null',(){expect(extractStudioSource(SourceFile('brief.txt',Uint8List.fromList(utf8.encode('A requirement')))),'A requirement');expect(extractStudioSource(SourceFile('brief.pdf',Uint8List(0))),isNull);});
}
