import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/app/reqviora_app.dart';
import 'package:reqviora_frontend/core/auth/auth_session.dart';
import 'package:reqviora_frontend/core/network/api_client.dart';

import 'browser_admin_mfa_checks.dart' show AdminFixtureInteract;

Future<void> exerciseApprovedRevisions(
  WidgetTester tester,
  ApiClient api,
  ApiClient browser,
  AdminFixtureInteract wait,
  AdminFixtureInteract tap,
) async {
  final project =
      await api.post('/api/projects', {
            'name': 'Approval fixture',
            'description': 'Isolated revisions and official ZIP verification',
          })
          as Map;
  final id = project['id'] as String;
  final path = '/api/projects/$id';
  const proposalText = 'Members need to sign in';
  final extracted =
      await api.post('$path/input-intelligence/requirements/extract', {
            'languageCode': 'en',
            'inputText': proposalText,
            'consentGranted': true,
            'evidence': [
              {
                'sourceId': 'SRC-INPUT',
                'locator': 'line 1',
                'quote': proposalText,
              },
            ],
          })
          as Map;
  final candidate = (extracted['candidates'] as List).single as Map;
  final requirement = candidate['id'] as String;
  await api.post('$path/requirements/$requirement/review', {
    'expectedRevision': 1,
    'decision': 'accept',
  });

  final route = '/projects/$id/builder/8';
  const firstScreen = 'Member sign in';
  const secondScreen = 'Updated member sign in';
  Future<void> prepare(String name, Object? token) async {
    final draft =
        await api.put('$path/drafts/current', {
              'expectedConcurrencyToken': token,
              'draft': {
                'studioV7': {
                  'targets': ['Mobile'],
                  'screens': [
                    {
                      'id': 'sign-in',
                      'name': name,
                      'features': ['Sign in'],
                      'elements': ['Button'],
                    },
                  ],
                },
              },
            })
            as Map;
    await api.post('$path/blueprints/map-studio', {
      'expectedConcurrencyToken': draft['concurrencyToken'],
      'links': [
        {
          'screenId': 'sign-in',
          'feature': 'Sign in',
          'requirementIds': [requirement],
        },
      ],
    });
  }

  final approved = find.byKey(const ValueKey('step08-approved-revision'));
  final approve = find.byKey(const ValueKey('step08-approve-button'));
  final validate = find.widgetWithText(FilledButton, 'Run Backend Validation');
  Future<Map> approveCurrent() async {
    appRouter.go(route);
    await wait(tester, validate);
    await wait(
      tester,
      find.byWidgetPredicate(
        (widget) =>
            widget is FilledButton &&
            widget.key == const ValueKey('step08-validation-button') &&
            widget.onPressed != null,
      ),
    );
    expect(tester.widget<FilledButton>(approve).onPressed, isNull);
    await tap(tester, validate);
    await wait(tester, find.byKey(const ValueKey('step08-validation-ready')));
    await tap(tester, approve);
    await tap(tester, find.text('Confirm Approval'));
    await wait(tester, approved);
    final current = await api.get('$path/drafts/current') as Map;
    expect(
      tester.widget<Text>(approved).data,
      'Approved revision: ${current['approvedRevisionId']}',
    );
    return current;
  }

  await prepare(firstScreen, null);
  final first = await approveCurrent();
  final firstId = first['approvedRevisionId'] as String;
  await expectLater(
    api.put('$path/drafts/current', {
      'draft': {'attemptedMutation': true},
      'expectedConcurrencyToken': first['concurrencyToken'],
    }),
    throwsA(
      isA<ApiException>().having((error) => error.statusCode, 'status', 409),
    ),
  );

  appRouter.go('/projects');
  await wait(tester, find.text('Create New Project'));
 Varmitha
  // The dashboard can appear before the outgoing Builder route is disposed.
  // Finish that transition before changing the draft through the fixture API,
  // so its auto-disposed workspace provider cannot retain the approved draft.
  final outgoing = find.byKey(
    const ValueKey('step08-validation-button'),
    skipOffstage: false,
  );
  for (var attempt = 0; attempt < 50; attempt++) {
    if (outgoing.evaluate().isEmpty) break;
    await tester.pump(const Duration(milliseconds: 100));
  }
  expect(outgoing, findsNothing, reason: 'Previous Builder must be disposed');
  await tester.pump();
  await tester.pump();

  // Complete route disposal before a second client starts a new draft.
  // Otherwise the previous auto-disposed workspace may still be observed.
  await tester.pumpAndSettle();
  expect(validate, findsNothing);
 develop
  final next =
      await api.post('$path/drafts/start-after-approval', {
            'expectedConcurrencyToken': first['concurrencyToken'],
          })
          as Map;
  expect(next['approvedRevisionId'], isNull);
  expect(next['version'] as int, greaterThan(first['version'] as int));
  await prepare(secondScreen, next['concurrencyToken']);
  final reopened = await api.get('$path/drafts/current') as Map;
  expect(reopened['approvedRevisionId'], isNull);
 Varmitha
  expect(reopened['version'] as int, greaterThan(next['version'] as int));

  expect(reopened['version'] as int, greaterThan(first['version'] as int));
 develop
  final second = await approveCurrent();
  final secondId = second['approvedRevisionId'] as String;
  expect(secondId, isNot(firstId));

  // Drop all account-local memory, then restore the real browser cookie session.
  authSession.signOut();
  appRouter.go(route);
  await wait(tester, find.byKey(const ValueKey('auth-email')));
  await browser.restoreBrowserSession();
  await wait(tester, approved);
  expect(tester.widget<Text>(approved).data, 'Approved revision: $secondId');
  expect(tester.widget<FilledButton>(validate).onPressed, isNull);

  final historical = find.ancestor(
    of: find.byWidgetPredicate(
      (widget) => widget is SelectableText && widget.data == firstId,
    ),
    matching: find.byType(Card),
  );
  await tap(
    tester,
    find.descendant(
      of: historical,
      matching: find.text('Create Official Export'),
    ),
  );
  await wait(tester, find.text('Official export is ready for download.'));
  final exports = await api.get('$path/exports') as List;
  final item = exports.cast<Map>().singleWhere(
    (row) => row['approvedRevisionId'] == firstId,
  );
  final exportCard = find.ancestor(
    of: find.text('Revision: $firstId'),
    matching: find.byType(Card),
  );
  await tap(
    tester,
    find.descendant(
      of: exportCard,
      matching: find.text('Download Official ZIP'),
    ),
  );
  await wait(tester, find.text('Official archive sent to browser download.'));
  final bytes = await api.getBytes(
    '$path/exports/${item['exportId']}/download',
  );
  final zip = ZipDecoder().decodeBytes(bytes, verify: true);
  final manifest =
      jsonDecode(utf8.decode(zip.findFile('manifest.json')!.content)) as Map;
  expect(manifest['projectId'], id);
  expect(manifest['revisionId'], firstId);
  final blueprint =
      jsonDecode(utf8.decode(zip.findFile('universal-blueprint.json')!.content))
          as Map;
  expect(((blueprint['screens'] as List).single as Map)['name'], firstScreen);
  expect(
    ((blueprint['requirements'] as List).single as Map)['id'],
    requirement,
  );
}
