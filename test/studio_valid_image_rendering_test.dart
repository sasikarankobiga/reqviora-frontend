import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:reqviora_frontend/features/studio_v7/domain/studio_state.dart';
import 'package:reqviora_frontend/features/studio_v7/presentation/studio_ui.dart';

void main() {
  final validImage =
      'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAFElEQVR4nGMsNLn3n4GBgYGJAQoAJesChroxPsQAAAAASUVORK5CYII=';

  for (final scenario in ['logo', 'component']) {
    testWidgets('Valid $scenario image renders correctly', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1440, 1200);

      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final draft = StudioDraft();
      late Widget preview;

      if (scenario == 'logo') {
        draft.logoData = validImage;
        preview = logoPreview(draft);
      } else {
        draft.assets.add({'name': 'Valid image', 'data': validImage});

        final screen = StudioScreen(
          id: 'valid-image-screen',
          name: 'Gallery',
          features: ['Image'],
          elements: ['Image'],
          properties: {
            'Image': {'kind': 'Image', 'assetIndex': 0},
          },
          generated: true,
        );

        draft.screens.add(screen);

        preview = PreviewPhone(draft: draft, screen: screen);
      }

      await tester.pumpWidget(
        MaterialApp(home: Scaffold(body: Center(child: preview))),
      );

      final finder = find.byType(Image);

      expect(finder, findsWidgets);

      final image = tester.widget<Image>(finder.last);
      final context = tester.element(finder.last);

      Object? decodingError;

      await tester.runAsync(() async {
        await precacheImage(
          image.image,
          context,
          onError: (error, stackTrace) {
            decodingError = error;
          },
        );
      });

      await tester.pumpAndSettle();

      expect(decodingError, isNull);
      expect(find.byIcon(Icons.broken_image_outlined), findsNothing);
      expect(tester.takeException(), isNull);

      final decodedImages = tester.widgetList<RawImage>(find.byType(RawImage));

      expect(decodedImages.any((widget) => widget.image != null), isTrue);
    });
  }
}
