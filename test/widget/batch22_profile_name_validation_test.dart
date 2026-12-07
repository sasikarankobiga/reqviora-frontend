import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';
import 'package:reqviora_frontend/features/auth/application/auth_providers.dart';
import 'package:reqviora_frontend/features/auth/data/auth_repository.dart';
import 'package:reqviora_frontend/features/auth/presentation/account_profile_page.dart';

void main() {
  setUp(() => authSession.signIn('profile-validation-test'));
  tearDown(authSession.signOut);

  for (final language in ['en', 'ta']) {
    testWidgets('Profile name validation and save in $language', (
      tester,
    ) async {
      var name = 'Existing Account';
      final updates = <String>[];

      final api = ApiClient(
        MockClient((request) async {
          if (request.method == 'PATCH') {
            expect(request.url.path, '/api/users/me/profile');
            name = jsonDecode(request.body)['displayName'] as String;
            updates.add(name);
            return http.Response(jsonEncode({'displayName': name}), 200);
          }

          expect(request.method, 'GET');
          expect(request.url.path, '/api/users/me');
          return http.Response(
            jsonEncode({
              'userId': '11111111-1111-4111-8111-111111111111',
              'displayName': name,
              'email': 'profile@example.test',
              'emailVerified': true,
            }),
            200,
          );
        }),
      );

      addTearDown(api.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(AuthRepository(api)),
          ],
          child: MaterialApp(
            locale: Locale(language),
            supportedLocales: const [Locale('en'), Locale('ta')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const AccountProfilePage(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      final edit = find.byKey(const ValueKey('profile-edit'));
      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();

      final field = find.byKey(const ValueKey('profile-edit-name'));
      final save = find.byKey(const ValueKey('profile-save-name'));

      for (final invalid in ['', ' ', 'A']) {
        await tester.enterText(field, invalid);
        await tester.tap(save);
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(updates, isEmpty);
        expect(
          find.text(
            language == 'ta'
                ? 'காட்சிப் பெயரில் குறைந்தது 2 எழுத்துகள் இருக்க வேண்டும்'
                : 'Display name must contain at least 2 characters',
          ),
          findsOneWidget,
        );
      }

      await tester.enterText(field, ' Updated Account ');
      await tester.tap(save);
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(updates, ['Updated Account']);
      expect(find.text('Updated Account'), findsOneWidget);

      await tester.ensureVisible(edit);
      await tester.tap(edit);
      await tester.pumpAndSettle();

      await tester.enterText(field, 'Cancelled Name');

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(updates, ['Updated Account']);
      expect(find.text('Updated Account'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
