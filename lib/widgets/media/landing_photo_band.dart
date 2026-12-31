import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../utility/responsive_layout.dart';
import 'cached_image_widget.dart';

/// Photo band for hub landings.
///
/// Overview keeps a full-width landscape band. Personal headings use a square
/// crop of the same landscape files, radius 16, [BoxFit.cover]. Surveys and
/// Devotionals landings use a taller photo-led hero with a warm bottom wash.
class LandingPhotoBand extends StatelessWidget {
  const LandingPhotoBand({
    super.key,
    required this.imageUrl,
    required this.height,
    this.width = double.infinity,
    this.alignment = Alignment.center,
    this.showWarmBottomGradient = false,
  });

  /// Square crop for Personal heading photos beside the actions.
  const LandingPhotoBand.square({
    super.key,
    required this.imageUrl,
    required double side,
  })  : height = side,
        width = side,
        alignment = Alignment.center,
        showWarmBottomGradient = false;

  /// Taller landing hero: crop alignment plus a warm bottom gradient.
  const LandingPhotoBand.hero({
    super.key,
    required this.imageUrl,
    required this.height,
    this.alignment = Alignment.center,
  })  : width = double.infinity,
        showWarmBottomGradient = true;

  /// About / Cell Groups Overview — phone.
  static const double overviewPhoneHeight = 200;

  /// About / Cell Groups Overview — wide.
  static const double overviewWideHeight = 250;

  /// Surveys / Devotionals landing hero — phone.
  static const double landingHeroPhoneHeight = 240;

  /// Surveys / Devotionals landing hero — wide.
  static const double landingHeroWideHeight = 320;

  /// Personal heading square — phone (window under tablet).
  static const double headingSquarePhoneSide = 120;

  /// Personal heading square cap — wide.
  static const double headingSquareWideMax = 240;

  /// Gap between the square and the actions — phone.
  static const double headingSquarePhoneGap = 12;

  /// Gap between the square and the actions — wide.
  static const double headingSquareWideGap = 16;

  static const double radius = 16;

  /// Warm charcoal wash so the photo meets the page without a hard crop.
  static const LinearGradient warmBottomGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x001C1917),
      Color(0x661C1917),
    ],
  );

  final String imageUrl;
  final double height;
  final double width;
  final Alignment alignment;
  final bool showWarmBottomGradient;

  static double overviewHeight({required bool wide}) =>
      wide ? overviewWideHeight : overviewPhoneHeight;

  static double landingHeroHeight({required bool wide}) =>
      wide ? landingHeroWideHeight : landingHeroPhoneHeight;

  /// Phone: 120. Wide: min(⅓ of [sectionWidth], 240).
  static double headingSquareSide({
    required bool wide,
    required double sectionWidth,
  }) {
    if (!wide) return headingSquarePhoneSide;
    return math.min(sectionWidth / 3, headingSquareWideMax);
  }

  static double headingSquareGap({required bool wide}) =>
      wide ? headingSquareWideGap : headingSquarePhoneGap;

  static double overviewHeightOf(BuildContext context) =>
      overviewHeight(wide: ResponsiveLayout.isWideScreenOf(context));

  static double landingHeroHeightOf(BuildContext context) =>
      landingHeroHeight(wide: ResponsiveLayout.isWideScreenOf(context));

  @override
  Widget build(BuildContext context) {
    final image = CachedImageWidget(
      imageUrl: imageUrl,
      height: height,
      width: width,
      fit: BoxFit.cover,
      alignment: alignment,
    );
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: showWarmBottomGradient
          ? SizedBox(
              height: height,
              width: width,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  const DecoratedBox(
                    decoration: BoxDecoration(gradient: warmBottomGradient),
                  ),
                ],
              ),
            )
          : image,
    );
  }
}
