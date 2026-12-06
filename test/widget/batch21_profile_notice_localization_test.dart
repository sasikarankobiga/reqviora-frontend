import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/auth/presentation/profile_localized_notices.dart';

void main() {
  const messages = <String, String>{
    'Profile updated.': 'சுயவிவரம் புதுப்பிக்கப்பட்டது.',
    'Email changed. Sign in with your new email address.':
        'மின்னஞ்சல் முகவரி மாற்றப்பட்டது. '
        'உங்கள் புதிய மின்னஞ்சல் முகவரியுடன் உள்நுழையவும்.',
    'Confirmation request accepted. Check your new email '
            'address for the confirmation link.':
        'உறுதிப்படுத்தல் கோரிக்கை ஏற்கப்பட்டது. '
        'உறுதிப்படுத்தல் இணைப்பிற்கு உங்கள் புதிய மின்னஞ்சலைச் சரிபார்க்கவும்.',
    'Your email will only change after you confirm '
            'the secure link sent to your new address.':
        'உங்கள் புதிய முகவரிக்கு அனுப்பப்பட்ட பாதுகாப்பான இணைப்பை '
        'உறுதிப்படுத்திய பின்னரே மின்னஞ்சல் முகவரி மாற்றப்படும்.',
  };

  for (final entry in messages.entries) {
    testWidgets('Account notice follows locale: ${entry.key}', (tester) async {
      Future<void> show(String language) async {
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('ta')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body: Builder(
                builder:
                    (context) =>
                        Text(localizedProfileNotice(context, entry.key)),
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
