import 'package:flutter/material.dart';

import '../src/theme/app_theme.dart';

/// Warm-editorial Welcome hero — crest + serif title, optional photography.
///
/// Compact mode sits above the auth tabs on phone. Atmosphere mode fills the
/// wide-layout photo column. Matches Personal's soft navy wash / border-first
/// language (`docs/ui/visual-language.md` Phase C).
class WelcomeHeroHeader extends StatelessWidget {
  const WelcomeHeroHeader({
    super.key,
    required this.theme,
    required this.colorScheme,
    required this.fadeAnimation,
    required this.scaleAnimation,
    this.atmosphere = false,
  });

  static const String heroImageAsset = 'assets/images/bible_reading.jpg';

  final ThemeData theme;
  final ColorScheme colorScheme;
  final Animation<double> fadeAnimation;
  final Animation<double> scaleAnimation;

  /// Full-height photo column (wide split). When false, a shorter phone band.
  final bool atmosphere;

  @override
  Widget build(BuildContext context) {
    final textScaleFactor = MediaQuery.textScalerOf(context).scale(1.0);
    final isLargeText = textScaleFactor > 1.2;

    return AnimatedBuilder(
      animation: fadeAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: scaleAnimation.value,
          child: Opacity(
            opacity: fadeAnimation.value,
            child: atmosphere
                ? _AtmosphereHero(
                    theme: theme,
                    colorScheme: colorScheme,
                    isLargeText: isLargeText,
                  )
                : _CompactHero(
                    theme: theme,
                    colorScheme: colorScheme,
                    isLargeText: isLargeText,
                  ),
          ),
        );
      },
    );
  }
}

class _CompactHero extends StatelessWidget {
  const _CompactHero({
    required this.theme,
    required this.colorScheme,
    required this.isLargeText,
  });

  final ThemeData theme;
  final ColorScheme colorScheme;
  final bool isLargeText;

  @override
  Widget build(BuildContext context) {
    final bandHeight = isLargeText ? 168.0 : 200.0;
    final logoSize = isLargeText ? 64.0 : 80.0;
    // Crest overlaps the photo band; total height keeps the brand block in flow.
    final overlap = logoSize * 0.45;
    final totalHeight = bandHeight + (isLargeText ? 120.0 : 132.0) - overlap;

    return SizedBox(
      height: totalHeight,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: bandHeight,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(color: colorScheme.primary),
                Image.asset(
                  WelcomeHeroHeader.heroImageAsset,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity,
                  color: colorScheme.primary.withValues(alpha: 0.35),
                  colorBlendMode: BlendMode.darken,
                  errorBuilder: (context, error, stackTrace) =>
                      const SizedBox.expand(),
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        colorScheme.primary.withValues(alpha: 0.25),
                        colorScheme.surface.withValues(alpha: 0.92),
                        colorScheme.surface,
                      ],
                      stops: const [0.0, 0.72, 1.0],
                    ),
                  ),
                ),
              ],
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: bandHeight - overlap,
            child: _BrandBlock(
              theme: theme,
              colorScheme: colorScheme,
              logoSize: logoSize,
              serifStyle: theme.textTheme.headlineMedium,
              taglineStyle: theme.textTheme.bodyLarge,
              onPhoto: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _AtmosphereHero extends StatelessWidget {
  const _AtmosphereHero({
    required this.theme,
    required this.colorScheme,
    required this.isLargeText,
  });

  final ThemeData theme;
  final ColorScheme colorScheme;
  final bool isLargeText;

  @override
  Widget build(BuildContext context) {
    final logoSize = isLargeText ? 88.0 : 112.0;

    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: colorScheme.primary),
        Image.asset(
          WelcomeHeroHeader.heroImageAsset,
          fit: BoxFit.cover,
          width: double.infinity,
          height: double.infinity,
          color: colorScheme.primary.withValues(alpha: 0.45),
          colorBlendMode: BlendMode.darken,
          errorBuilder: (context, error, stackTrace) =>
              const SizedBox.expand(),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                colorScheme.primary.withValues(alpha: 0.55),
                colorScheme.primary.withValues(alpha: 0.75),
                const Color(0xFF0F1A28).withValues(alpha: 0.88),
              ],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
            child: Align(
              alignment: Alignment.bottomLeft,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: _BrandBlock(
                  theme: theme,
                  colorScheme: colorScheme,
                  logoSize: logoSize,
                  serifStyle: theme.textTheme.displaySmall,
                  taglineStyle: theme.textTheme.titleMedium,
                  onPhoto: true,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BrandBlock extends StatelessWidget {
  const _BrandBlock({
    required this.theme,
    required this.colorScheme,
    required this.logoSize,
    required this.serifStyle,
    required this.taglineStyle,
    required this.onPhoto,
  });

  final ThemeData theme;
  final ColorScheme colorScheme;
  final double logoSize;
  final TextStyle? serifStyle;
  final TextStyle? taglineStyle;
  final bool onPhoto;

  @override
  Widget build(BuildContext context) {
    final titleColor = onPhoto ? Colors.white : colorScheme.onSurface;
    final taglineColor = onPhoto
        ? Colors.white.withValues(alpha: 0.85)
        : colorScheme.onSurfaceVariant;
    final gold = theme.extension<CtrimColors>()?.gold ??
        colorScheme.tertiary;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          onPhoto ? CrossAxisAlignment.start : CrossAxisAlignment.center,
      children: [
        _CrestMark(
          size: logoSize,
          colorScheme: colorScheme,
          elevated: onPhoto,
        ),
        SizedBox(height: onPhoto ? 28 : 20),
        Text(
          'Welcome to CTRIM',
          textAlign: onPhoto ? TextAlign.start : TextAlign.center,
          style: serifStyle?.copyWith(
            fontFamily: theme.textTheme.displaySmall?.fontFamily,
            fontWeight: FontWeight.w600,
            color: titleColor,
            height: 1.15,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: 36,
          height: 2,
          decoration: BoxDecoration(
            color: gold.withValues(alpha: onPhoto ? 0.9 : 0.75),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Connect, grow, and thrive in faith',
          textAlign: onPhoto ? TextAlign.start : TextAlign.center,
          style: taglineStyle?.copyWith(
            color: taglineColor,
            height: 1.4,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}

class _CrestMark extends StatelessWidget {
  const _CrestMark({
    required this.size,
    required this.colorScheme,
    required this.elevated,
  });

  final double size;
  final ColorScheme colorScheme;
  final bool elevated;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: elevated
            ? Colors.white.withValues(alpha: 0.95)
            : colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(size * 0.28),
        border: Border.all(
          color: elevated
              ? Colors.white.withValues(alpha: 0.4)
              : colorScheme.outlineVariant,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        'assets/images/ctrim_logo.png',
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) {
          return Icon(
            Icons.church_rounded,
            size: size * 0.5,
            color: colorScheme.primary,
          );
        },
      ),
    );
  }
}

/// Sticky tab bar shell for the Welcome NestedScrollView.
class StickyTabBarDelegate extends SliverPersistentHeaderDelegate {
  StickyTabBarDelegate({required this.child});

  final Widget child;

  @override
  double get minExtent => 72.0;

  @override
  double get maxExtent => 72.0;

  @override
  Widget build(
      BuildContext context, double shrinkOffset, bool overlapsContent) {
    return child;
  }

  @override
  bool shouldRebuild(StickyTabBarDelegate oldDelegate) {
    return false;
  }
}
