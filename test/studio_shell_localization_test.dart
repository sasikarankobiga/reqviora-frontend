import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_shell.dart';

void main() {
  testWidgets('Studio drawer and compact header retain localized controls', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const id = 'shell-localization-test';
    final controller = studioFor(id);
    controller.draft.name = 'Original Project Name';
    final initialStep = controller.draft.highestStep;
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          supportedLocales: [Locale('en'), Locale('ta')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          locale: Locale('ta'),
          home: StudioShell(
            projectId: id,
            title: 'Test',
            step: 1,
            child: Text('Test content'),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('திட்ட அமைப்புகள்'), findsOneWidget);
    expect(find.byTooltip('வெளியேறு'), findsOneWidget);
    expect(tester.takeException(), isNull);

    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    expect(find.text('எனது திட்டங்கள்'), findsOneWidget);
    expect(find.text('உள்ளீட்டுப் பணியிடம்'), findsOneWidget);
    expect(find.text('1. அடையாளம் மற்றும் பயனர்கள்'), findsOneWidget);
    expect(find.text('Original Project Name'), findsOneWidget);
    expect(controller.draft.highestStep, initialStep);
    expect(tester.takeException(), isNull);
  });
}
