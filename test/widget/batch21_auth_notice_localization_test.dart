import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/auth/presentation/auth_localized_notices.dart';

void main() {
  const messages = <String, String>{
    'Registration completed. Check your email for a '
            'verification link before signing in.':
        'பதிவு முடிந்தது. உள்நுழைவதற்கு முன் உறுதிப்படுத்தல் '
        'இணைப்பிற்கு உங்கள் மின்னஞ்சலைச் சரிபார்க்கவும்.',
    'Or continue with': 'அல்லது இதன் மூலம் தொடரவும்',
    'Google sign-in is not configured on this backend.':
        'இந்தப் பின்தளத்தில் Google உள்நுழைவு அமைக்கப்படவில்லை.',
    'A new sign-in code was requested.':
        'புதிய உள்நுழைவுக் குறியீடு கோரப்பட்டது.',
    'Check your email for a sign-in code.':
        'உள்நுழைவுக் குறியீட்டிற்கு உங்கள் மின்னஞ்சலைப் பார்க்கவும்.',
    'The sign-in code expired. Sign in again to request a new code.':
        'உள்நுழைவுக் குறியீடு காலாவதியானது. புதிய குறியீட்டைக் கோர மீண்டும் உள்நுழையவும்.',
  };

  for (final entry in messages.entries) {
    testWidgets('Auth notice follows locale: ${entry.key}', (tester) async {
      Future<void> show(String language) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('ta')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body: Builder(
                builder:
                    (context) => Text(localizedAuthNotice(context, entry.key)),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      await show('en');
      expect(find.text(entry.key), findsOneWidget);

      await show('ta');
      expect(find.text(entry.value), findsOneWidget);
      expect(find.text(entry.key), findsNothing);

      await show('en');
      expect(find.text(entry.key), findsOneWidget);
      expect(find.text(entry.value), findsNothing);

      expect(tester.takeException(), isNull);
    });
  }
}
