import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/projects/presentation/project_error_messages.dart';

void main() {
  for (final language in ['en', 'ta']) {
    for (final status in [0, 400, 401, 403, 404, 409, 429, 500, 503]) {
      testWidgets('Safe project error $status in $language', (tester) async {
        const secret = 'private-internal-server-details';
        late String message;

        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('ta')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Builder(
              builder: (context) {
                message = projectErrorMessage(
                  context,
                  ApiException(status, secret),
                );
                return Text(message);
              },
            ),
          ),
        );

        expect(message, isNotEmpty);
        expect(message, isNot(contains(secret)));
        expect(RegExp(r'[\u0B80-\u0BFF]').hasMatch(message), language == 'ta');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('Unknown exceptions remain private in $language', (
      tester,
    ) async {
      const secret = 'private-unexpected-exception';
      late String message;

      await tester.pumpWidget(
        MaterialApp(
          locale: Locale(language),
          supportedLocales: const [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Builder(
            builder: (context) {
              message = projectErrorMessage(context, StateError(secret));
              return Text(message);
            },
          ),
        ),
      );

      expect(message, isNotEmpty);
      expect(message, isNot(contains(secret)));
      expect(tester.takeException(), isNull);
    });
  }
}
