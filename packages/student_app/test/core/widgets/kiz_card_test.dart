import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:student_app/core/widgets/kiz_card.dart';
import 'package:student_app/core/widgets/kiz_status.dart';

void main() {
  testWidgets(
      'spined KizCard lays out a LayoutBuilder child without intrinsic error',
      (tester) async {
    // A spined card must not force intrinsic layout on its child: widgets like
    // QrImageView size themselves with an internal LayoutBuilder, which throws
    // "LayoutBuilder does not support returning intrinsic dimensions" when an
    // ancestor (previously IntrinsicHeight) queries intrinsics. Reproduce with
    // a bare LayoutBuilder — the same failure the QR triggered.
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              KizCard(
                spineKind: KizStatusKind.active,
                child: LayoutBuilder(
                  builder: (context, constraints) =>
                      const SizedBox(width: 100, height: 100),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
  });
}
