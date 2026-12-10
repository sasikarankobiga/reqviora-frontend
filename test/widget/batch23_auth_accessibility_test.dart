import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/auth/presentation/auth_page.dart';

void main() {
  Future<void> openPage(
    WidgetTester tester,
    String language, {
    bool register = false,
  }) async {
    await tester.binding.setSurfaceSize(const Size(900, 1000));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: AuthPage(register: register),
        ),
      ),
    );

    await tester.pumpAndSettle();
  }

  for (final language in ['en', 'ta']) {
    testWidgets('Registration autofill is configured in $language', (
      tester,
    ) async {
      await openPage(tester, language, register: true);

      final group = tester.widget<AutofillGroup>(find.byType(AutofillGroup));

      expect(group.onDisposeAction, AutofillContextAction.cancel);

      final password = find.descendant(
        of: find.byKey(const ValueKey('auth-password')),
        matching: find.byType(EditableText),
      );

      final confirm = find.descendant(
        of: find.byKey(const ValueKey('auth-confirm-password')),
        matching: find.byType(EditableText),
      );

      expect(
        tester.widget<EditableText>(password).autofillHints,
        contains(AutofillHints.newPassword),
      );

      expect(
        tester.widget<EditableText>(confirm).autofillHints,
        contains(AutofillHints.newPassword),
      );

      expect(tester.takeException(), isNull);
    });

    testWidgets(
      'MFA focus and authenticator or recovery input work in $language',
      (tester) async {
        await openPage(tester, language);

        final toggle = find.byKey(const ValueKey('auth-toggle-mfa'));

        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await tester.pumpAndSettle();

        final otp = find.byKey(const ValueKey('auth-otp'));
        final field = tester.widget<TextFormField>(otp);

        final editable = tester.widget<EditableText>(
          find.descendant(of: otp, matching: find.byType(EditableText)),
        );

        expect(editable.focusNode.hasFocus, isTrue);
        expect(editable.keyboardType, TextInputType.number);
        expect(editable.textInputAction, TextInputAction.done);
        expect(editable.autofillHints, contains(AutofillHints.oneTimeCode));

        await tester.enterText(otp, '12a345678');
        await tester.pump();
        expect(field.controller?.text, '123456');
        expect(field.validator?.call('123456'), isNull);

        final recoveryToggle = find.byKey(
          const ValueKey('auth-toggle-recovery-code'),
        );
        await tester.ensureVisible(recoveryToggle);
        await tester.tap(recoveryToggle);
        await tester.pumpAndSettle();
        final recoveryField = tester.widget<TextFormField>(otp);
        final recoveryInput = tester.widget<EditableText>(
          find.descendant(of: otp, matching: find.byType(EditableText)),
        );
        expect(recoveryInput.focusNode.hasFocus, isTrue);
        expect(recoveryInput.keyboardType, TextInputType.text);
        await tester.enterText(otp, 'a1b2c3d4e5f6');
        await tester.pump();
        expect(recoveryField.controller?.text, 'a1b2c3d4e5');
        expect(recoveryField.validator?.call('a1b2c3d4e5'), isNull);
        expect(recoveryField.validator?.call('12a345'), isNotNull);
        expect(recoveryField.validator?.call('zzzzzzzzzz'), isNotNull);

        await tester.ensureVisible(toggle);
        await tester.tap(toggle);
        await tester.pumpAndSettle();

        expect(otp, findsNothing);
        expect(field.controller?.text, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
