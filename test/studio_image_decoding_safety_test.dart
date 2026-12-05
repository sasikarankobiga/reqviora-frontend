import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  testWidgets('Missing logo uses preset fallback', (tester) async {
    final draft = StudioDraft()..logoPreset = 'Spark';

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: logoPreview(draft))),
    );

    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Malformed logo base64 uses preset fallback', (tester) async {
    final draft =
        StudioDraft()
          ..logoPreset = 'Spark'
          ..logoData = 'data:image/png;base64,%%%';

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: logoPreview(draft))),
    );

    expect(find.byIcon(Icons.auto_awesome), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Corrupted logo bytes show image fallback', (tester) async {
    final draft = StudioDraft()..logoData = 'data:image/png;base64,SGVsbG8=';

    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: logoPreview(draft))),
    );

    await tester.runAsync(() async {
      await precacheImage(
        (tester.widget<Image>(find.byType(Image))).image,
        tester.element(find.byType(Image)),
        onError: (error, stackTrace) {},
      );
    });

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.broken_image_outlined), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(draft.logoData, 'data:image/png;base64,SGVsbG8=');
  });

  testWidgets('Malformed component image shows fallback', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1200);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final draft = StudioDraft();

    draft.assets.add({
      'name': 'Invalid image',
      'data': 'data:image/png;base64,%%%',
    });

    final screen = StudioScreen(
      id: 'image-screen',
      name: 'Gallery',
      features: ['Image'],
      elements: ['Image'],
      properties: {
        'Image': {'kind': 'Image', 'assetIndex': 0},
      },
      generated: true,
    );

    draft.screens.add(screen);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: PreviewPhone(draft: draft, screen: screen)),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.broken_image_outlined), findsWidgets);
    expect(tester.takeException(), isNull);

    expect(draft.assets.single['data'], 'data:image/png;base64,%%%');
  });

  testWidgets('Corrupted component bytes show fallback', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1440, 1200);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const invalidImage = 'data:image/png;base64,SGVsbG8=';

    final draft = StudioDraft();

    draft.assets.add({'name': 'Corrupted image', 'data': invalidImage});

    final screen = StudioScreen(
      id: 'corrupted-image-screen',
      name: 'Gallery',
      features: ['Image'],
      elements: ['Image'],
      properties: {
        'Image': {'kind': 'Image', 'assetIndex': 0},
      },
      generated: true,
    );

    draft.screens.add(screen);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: PreviewPhone(draft: draft, screen: screen)),
        ),
      ),
    );

    final images = find.byType(Image);

    expect(images, findsWidgets);

    await tester.runAsync(() async {
      final image = tester.widget<Image>(images.last);

      await precacheImage(
        image.image,
        tester.element(images.last),
        onError: (error, stackTrace) {},
      );
    });

    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.broken_image_outlined), findsWidgets);

    expect(tester.takeException(), isNull);
    expect(draft.assets.single['data'], invalidImage);
  });
}
