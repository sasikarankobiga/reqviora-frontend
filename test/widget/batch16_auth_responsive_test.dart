import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/auth/presentation/auth_page.dart';

void main() {
  const widths = [320.0, 375.0, 430.0, 768.0, 1024.0, 1440.0, 1920.0];

  for (final language in ['en', 'ta']) {
    for (final width in widths) {
      for (final register in [false, true]) {
        testWidgets('Auth $language $width register=$register', (tester) async {
          await tester.binding.setSurfaceSize(Size(width, 900));

          addTearDown(() async {
            await tester.binding.setSurfaceSize(null);
          });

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

          expect(tester.takeException(), isNull);

          expect(find.byKey(const ValueKey('auth-email')), findsOneWidget);

          expect(find.byKey(const ValueKey('auth-password')), findsOneWidget);

          expect(
            find.byKey(const ValueKey('app-language-switcher')),
            findsOneWidget,
          );

          final submit = find.byKey(const ValueKey('auth-submit'));

          await tester.ensureVisible(submit);
          await tester.pumpAndSettle();

          expect(submit.hitTestable(), findsOneWidget);
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
