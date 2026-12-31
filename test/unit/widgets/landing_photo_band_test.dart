import 'package:ctrim_app/widgets/media/cached_image_widget.dart';
import 'package:ctrim_app/widgets/media/landing_photo_band.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overview and heading heights stay in the locked bands', () {
    expect(LandingPhotoBand.overviewHeight(wide: false), 200);
    expect(LandingPhotoBand.overviewHeight(wide: true), 250);
    expect(
        LandingPhotoBand.headingHeight(wide: false), inInclusiveRange(96, 120));
    expect(
        LandingPhotoBand.headingHeight(wide: true), inInclusiveRange(96, 120));
    expect(
      LandingPhotoBand.headingHeight(wide: true),
      greaterThan(LandingPhotoBand.headingHeight(wide: false)),
    );
  });

  testWidgets('paints a cover-cropped cached image at the given height',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LandingPhotoBand(
            imageUrl: 'https://example.com/landing.jpg',
            height: 96,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 3));

    final image =
        tester.widget<CachedImageWidget>(find.byType(CachedImageWidget));
    expect(image.imageUrl, 'https://example.com/landing.jpg');
    expect(image.height, 96);
    expect(image.fit, BoxFit.cover);
    expect(tester.getSize(find.byType(LandingPhotoBand)).height, 96);
  });
}
