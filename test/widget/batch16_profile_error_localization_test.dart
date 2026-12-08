import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/auth/presentation/profile_localized_errors.dart';

void main() {
  testWidgets('Profile errors follow the current locale', (tester) async {
    const english = 'Something went wrong. Please try again.';
    const tamil = 'ஏதோ தவறு ஏற்பட்டது. மீண்டும் முயற்சிக்கவும்.';

    Future<void> show(String language) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => Text(localizedProfileError(context, english)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show('en');
    expect(find.text(english), findsOneWidget);

    await show('ta');
    expect(find.text(tamil), findsOneWidget);
    expect(find.text(english), findsNothing);

    await show('en');
    expect(find.text(english), findsOneWidget);
    expect(find.text(tamil), findsNothing);

    expect(tester.takeException(), isNull);
  });
}
