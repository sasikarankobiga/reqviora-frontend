import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/prebuilder/presentation/ai_extraction_panel.dart';
import 'package:reqviora_frontend/features/workspace/domain/workspace.dart';

void main() {
  for (final language in ['en', 'ta']) {
    testWidgets('AI extraction labels preserve source text ($language)',
        (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 1400);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      const workspace = Workspace(
        projectId: 'localization-fixture',
        draftId: 'draft',
        version: 1,
        projectName: 'Library',
        designTargets: [],
        sections: {
          'sources': [
            {'id': 'source-1', 'text': 'Users must sign in.'},
          ],
          'aiCandidates': [
            {
              'id': 'REQ-001',
              'title': 'Sign in',
              'description': 'Users must sign in.',
              'confidence': 0.95,
              'evidence': [
                {'sourceId': 'source-1', 'quote': 'Users must sign in.'},
              ],
            },
          ],
        },
      );
      final tamil = language == 'ta';
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: AiExtractionPanel(workspace: workspace, disabled: true),
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text(tamil ? '1 உரை மூலங்கள் உள்ளன' : '1 text sources available'), findsOneWidget);
      expect(find.text(tamil ? 'AI நம்பிக்கை அளவு: 0.95' : 'AI confidence: 0.95'), findsOneWidget);
      expect(find.text(tamil ? 'ஆதாரம்: source-1 - Users must sign in.' : 'Evidence: source-1 - Users must sign in.'), findsOneWidget);
      expect(find.text(tamil ? 'சேவையக மதிப்பாய்வு இன்னும் ஏற்றப்படவில்லை' : 'Not staged on server'), findsOneWidget);
      expect(find.text('Sign in'), findsOneWidget);
      expect(find.text('Users must sign in.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
