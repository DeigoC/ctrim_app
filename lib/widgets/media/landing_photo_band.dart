import 'package:flutter/material.dart';

import '../../utility/responsive_layout.dart';
import 'cached_image_widget.dart';

/// Full-width landscape photo band for hub landings.
///
/// Matches Information → About: radius 16, [BoxFit.cover], height from the
/// landing kind. Source photos should be landscape so the short crop keeps
/// the subject near the vertical centre.
class LandingPhotoBand extends StatelessWidget {
  const LandingPhotoBand({
    super.key,
    required this.imageUrl,
    required this.height,
  });

  /// About / Cell Groups Overview — phone.
  static const double overviewPhoneHeight = 200;

  /// About / Cell Groups Overview — wide.
  static const double overviewWideHeight = 250;

  /// Personal heading — phone. Lock is 96–120.
  static const double headingPhoneHeight = 96;

  /// Personal heading — wide. Lock is 96–120.
  static const double headingWideHeight = 120;

  static const double radius = 16;

  final String imageUrl;
  final double height;

  static double overviewHeight({required bool wide}) =>
      wide ? overviewWideHeight : overviewPhoneHeight;

  static double headingHeight({required bool wide}) =>
      wide ? headingWideHeight : headingPhoneHeight;

  static double overviewHeightOf(BuildContext context) =>
      overviewHeight(wide: ResponsiveLayout.isWideScreenOf(context));

  static double headingHeightOf(BuildContext context) =>
      headingHeight(wide: ResponsiveLayout.isWideScreenOf(context));

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: CachedImageWidget(
        imageUrl: imageUrl,
        height: height,
        width: double.infinity,
        fit: BoxFit.cover,
      ),
    );
  }
}
