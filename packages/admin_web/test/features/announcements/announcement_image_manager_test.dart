import 'dart:typed_data';

import 'package:admin_web/features/announcements/presentation/announcement_image_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// A valid, decodable 1x1 PNG so [Image.memory] previews don't throw.
final _pngBytes = Uint8List.fromList(img.encodePng(img.Image(width: 1, height: 1)));

void main() {
  testWidgets('disables Add when at 10 images', (tester) async {
    final controller = AnnouncementImageController()
      ..initFromKeys(List.generate(10, (i) => 'announcements/$i.jpg'));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnouncementImageManager(
            controller: controller,
            loadBytes: (_) async => _pngBytes,
            pickFiles: () async => const [],
          ),
        ),
      ),
    );
    await tester.pump();

    final addButton = tester.widget<ElevatedButton>(
      find.widgetWithText(ElevatedButton, 'Add images'),
    );
    expect(addButton.onPressed, isNull); // disabled at cap
  });

  testWidgets('picked files are appended up to the cap', (tester) async {
    final controller = AnnouncementImageController();
    final picked = List.generate(
      12,
      (_) => (bytes: _pngBytes, mimeType: 'image/png'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AnnouncementImageManager(
            controller: controller,
            loadBytes: (_) async => _pngBytes,
            pickFiles: () async => picked,
          ),
        ),
      ),
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Add images'));
    await tester.pump();

    expect(controller.slots.length, 10); // capped
    expect(controller.toUploads().length, 10);
  });
}
