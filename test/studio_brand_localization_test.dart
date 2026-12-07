import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_brand_assets.dart';

void main() {
  testWidgets('Tamil branding preserves preset identifiers and project colors', (
    tester,
  ) async {
    final controller = StudioController('localized-brand-assets');
    addTearDown(controller.dispose);
    final draft = controller.draft;
    final primary = draft.primaryColor;
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: const [Locale('en'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('ta'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: StudioBrandAssets(controller: controller),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('சின்னம் மற்றும் படங்கள்'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, 'உலகம்'));
    await tester.pumpAndSettle();
    expect(draft.logoPreset, 'Globe');
    expect(draft.primaryColor, primary);
    expect(find.text('பதிவேற்று / மாற்று'), findsOneWidget);
    expect(find.text('படத்தைச் சேர்'), findsOneWidget);

    draft.approved = true;
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      MaterialApp(
        supportedLocales: const [Locale('en'), Locale('ta')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        locale: const Locale('ta'),
        home: Scaffold(
          body: StudioBrandAssets(controller: controller),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final globe = tester.widget<ChoiceChip>(
      find.widgetWithText(ChoiceChip, 'உலகம்'),
    );
    expect(globe.onSelected, isNull);
    expect(draft.logoPreset, 'Globe');
    expect(tester.takeException(), isNull);
  });
}
