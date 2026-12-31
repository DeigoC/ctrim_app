import 'package:ctrim_app/widgets/media/cached_image_widget.dart';
import 'package:ctrim_app/widgets/media/landing_photo_band.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('overview heights stay 200 phone / 250 wide', () {
    expect(LandingPhotoBand.overviewHeight(wide: false), 200);
    expect(LandingPhotoBand.overviewHeight(wide: true), 250);
  });

  test('landing hero heights stay 240 phone / 320 wide', () {
    expect(LandingPhotoBand.landingHeroHeight(wide: false), 240);
    expect(LandingPhotoBand.landingHeroHeight(wide: true), 320);
    expect(LandingPhotoBand.landingHeroPhoneHeight, 240);
    expect(LandingPhotoBand.landingHeroWideHeight, 320);
  });

  test('Personal heading squares follow the 1b size lock', () {
    expect(
      LandingPhotoBand.headingSquareSide(wide: false, sectionWidth: 400),
      LandingPhotoBand.headingSquarePhoneSide,
    );
    expect(LandingPhotoBand.headingSquarePhoneSide, 120);
    expect(
      LandingPhotoBand.headingSquareSide(wide: true, sectionWidth: 600),
      200,
    );
    expect(
      LandingPhotoBand.headingSquareSide(wide: true, sectionWidth: 900),
      LandingPhotoBand.headingSquareWideMax,
    );
    expect(LandingPhotoBand.headingSquareWideMax, 240);
    expect(LandingPhotoBand.headingSquareGap(wide: false), 12);
    expect(LandingPhotoBand.headingSquareGap(wide: true), 16);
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

  testWidgets('square constructor paints equal sides', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LandingPhotoBand.square(
            imageUrl: 'https://example.com/square.jpg',
            side: 120,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 3));

    final size = tester.getSize(find.byType(LandingPhotoBand));
    expect(size.width, 120);
    expect(size.height, 120);
    final image =
        tester.widget<CachedImageWidget>(find.byType(CachedImageWidget));
    expect(image.width, 120);
    expect(image.height, 120);
    expect(image.fit, BoxFit.cover);
  });

  testWidgets('hero paints cover crop, alignment, and a warm bottom wash',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LandingPhotoBand.hero(
            imageUrl: 'https://example.com/hero.jpg',
            height: 240,
            alignment: Alignment.centerLeft,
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
    expect(image.imageUrl, 'https://example.com/hero.jpg');
    expect(image.height, 240);
    expect(image.fit, BoxFit.cover);
    expect(image.alignment, Alignment.centerLeft);
    expect(tester.getSize(find.byType(LandingPhotoBand)).height, 240);

    final wash = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(LandingPhotoBand),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).gradient ==
                  LandingPhotoBand.warmBottomGradient,
        ),
      ),
    );
    expect(
      (wash.decoration as BoxDecoration).gradient,
      LandingPhotoBand.warmBottomGradient,
    );
  });
}
