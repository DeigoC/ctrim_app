import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../utility/responsive_layout.dart';
import 'cached_image_widget.dart';

/// Photo band for hub landings.
///
/// Overview keeps a full-width landscape band. Personal headings use a square
/// crop of the same landscape files, radius 16, [BoxFit.cover].
class LandingPhotoBand extends StatelessWidget {
  const LandingPhotoBand({
    super.key,
    required this.imageUrl,
    required this.height,
    this.width = double.infinity,
  });

  /// Square crop for Personal heading photos beside the actions.
  const LandingPhotoBand.square({
    super.key,
    required this.imageUrl,
    required double side,
  })  : height = side,
        width = side;

  /// About / Cell Groups Overview — phone.
  static const double overviewPhoneHeight = 200;

  /// About / Cell Groups Overview — wide.
  static const double overviewWideHeight = 250;

  /// Personal heading square — phone (window under tablet).
  static const double headingSquarePhoneSide = 120;

  /// Personal heading square cap — wide.
  static const double headingSquareWideMax = 240;

  /// Gap between the square and the actions — phone.
  static const double headingSquarePhoneGap = 12;

  /// Gap between the square and the actions — wide.
  static const double headingSquareWideGap = 16;

  static const double radius = 16;

  final String imageUrl;
  final double height;
  final double width;

  static double overviewHeight({required bool wide}) =>
      wide ? overviewWideHeight : overviewPhoneHeight;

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

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedImageWidget(
        imageUrl: imageUrl,
        height: height,
        width: width,
        fit: BoxFit.cover,
      ),
    );
  }
}
