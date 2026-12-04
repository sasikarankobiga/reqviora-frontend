import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/privacy/presentation/privacy_center_widgets.dart';

void main() {
  testWidgets(
    'privacy reauthentication closes cleanly and preserves the input',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      PrivacyReauthentication? submitted;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => TextButton(
                    onPressed: () async {
                      submitted = await showPrivacySecretDialog(
                        context,
                        deletion: true,
                      );
                    },
                    child: const Text('Open request'),
                  ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open request'));
      await tester.pumpAndSettle();
      final fields = find.byType(TextField);
      expect(tester.widget<TextField>(fields.first).obscureText, isTrue);
      await tester.enterText(fields.first, ' test password ');
      await tester.enterText(fields.last, 'DELETE MY ACCOUNT');
      await tester.tap(find.text('Submit request'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(submitted?.password, ' test password ');
      expect(submitted?.confirmation, 'DELETE MY ACCOUNT');
    },
  );
}
