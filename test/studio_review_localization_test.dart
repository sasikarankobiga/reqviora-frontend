import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_review_overview.dart';
import 'package:reqviora_frontend/l10n/app_localizations.dart';

void main() {
  testWidgets('Review overview switches language without changing draft',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1200, 1000);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final draft = StudioDraft()..name = 'Library Project';
    final originalName = draft.name;
    final originalScreens = draft.screens.length;
    final originalAudiences = draft.audiences.length;

    Future<void> render(Locale locale) async {
      await tester.pumpWidget(MaterialApp(
        locale: locale,
        localizationsDelegates:
            AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: StudioReviewOverview(draft: draft),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    await render(const Locale('ta'));

    expect(find.text('மதிப்பாய்வுச் சுருக்கம்'), findsOneWidget);
    expect(find.text('மொத்தத் திரைகள்'), findsOneWidget);
    expect(find.text('பயனர் வழித்தடங்கள்'), findsOneWidget);
    expect(find.text('பயனர் குழுக்கள்'), findsOneWidget);
    expect(find.text('கூறுகள்'), findsOneWidget);
    expect(find.text('சரிபார்ப்பு'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await render(const Locale('en'));

    expect(find.text('Review Summary'), findsOneWidget);
    expect(find.text('Total Screens'), findsOneWidget);
    expect(find.text('User Flows'), findsOneWidget);
    expect(find.text('Audiences'), findsOneWidget);
    expect(find.text('Components'), findsOneWidget);
    expect(find.text('Validation'), findsOneWidget);

    expect(draft.name, originalName);
    expect(draft.screens.length, originalScreens);
    expect(draft.audiences.length, originalAudiences);
    expect(tester.takeException(), isNull);
  });
}