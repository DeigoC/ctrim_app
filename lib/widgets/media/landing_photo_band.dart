import 'package:flutter/material.dart';

import '../../utility/responsive_layout.dart';
import 'cached_image_widget.dart';

/// Photo band for hub landings.
///
/// Overview paints a photo-led hero with the Life in small groups copy.
/// Personal paints one landscape photo on the profile greeting. Surveys and
/// Devotionals landings use a taller photo-led hero with a warm bottom wash.
class LandingPhotoBand extends StatelessWidget {
  const LandingPhotoBand({
    super.key,
    required this.imageUrl,
    required this.height,
    this.width = double.infinity,
    this.alignment = Alignment.center,
    this.showWarmBottomGradient = false,
    this.borderRadius = radius,
  });

  /// Taller landing hero: crop alignment plus a warm bottom gradient.
  const LandingPhotoBand.hero({
    super.key,
    required this.imageUrl,
    required this.height,
    this.alignment = Alignment.center,
  })  : width = double.infinity,
        showWarmBottomGradient = true,
        borderRadius = radius;

  /// Cell Groups Overview hero — phone.
  static const double overviewPhoneHeight = 240;

  /// Cell Groups Overview hero — wide.
  static const double overviewWideHeight = 320;

  /// Personal profile greeting photo — phone.
  static const double personalHubPhoneHeight = 180;

  /// Personal profile greeting photo — wide.
  static const double personalHubWideHeight = 240;

  /// Surveys / Devotionals landing hero — phone.
  static const double landingHeroPhoneHeight = 240;

  /// Surveys / Devotionals landing hero — wide.
  static const double landingHeroWideHeight = 320;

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
  final double borderRadius;

  static double overviewHeight({required bool wide}) =>
      wide ? overviewWideHeight : overviewPhoneHeight;

  static double personalHubHeight({required bool wide}) =>
      wide ? personalHubWideHeight : personalHubPhoneHeight;

  static double landingHeroHeight({required bool wide}) =>
      wide ? landingHeroWideHeight : landingHeroPhoneHeight;

  static double overviewHeightOf(BuildContext context) =>
      overviewHeight(wide: ResponsiveLayout.isWideScreenOf(context));

  static double personalHubHeightOf(BuildContext context) =>
      personalHubHeight(wide: ResponsiveLayout.isWideScreenOf(context));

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
      borderRadius: BorderRadius.circular(borderRadius),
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
