import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../utility/responsive_layout.dart';

/// Crest-derived brand roles for the warm editorial theme spine.
///
/// Hex values stay in the families locked in `docs/ui/visual-language.md`.
abstract final class CtrimPalette {
  /// Soft stone canvas (light).
  static const Color canvasLight = Color(0xFFF8F7F4);

  /// Deep charcoal body text (light).
  static const Color textLight = Color(0xFF1C1917);

  /// Warm 1px border (light).
  static const Color borderLight = Color(0xFFE7E5E4);

  /// Crest banner navy — primary accent (light surfaces / filled controls).
  static const Color navy = Color(0xFF183050);

  /// Lifted navy for dark surfaces (icons, links, focus — same brand, readable).
  static const Color navyOnDark = Color(0xFF9BB4D0);

  /// Crest gold / bronze — rare highlight only.
  static const Color gold = Color(0xFFC88810);

  /// Lifted gold for dark surfaces.
  static const Color goldOnDark = Color(0xFFD4A017);

  /// Warm charcoal canvas (dark).
  static const Color canvasDark = Color(0xFF1C1917);

  /// Lighter charcoal panel (dark).
  static const Color panelDark = Color(0xFF292524);

  /// Warm border (dark).
  static const Color borderDark = Color(0xFF44403C);

  /// Warm off-white body text (dark).
  static const Color textDark = Color(0xFFF5F5F4);
}

/// Extra brand colours that do not map cleanly onto [ColorScheme] roles.
@immutable
class CtrimColors extends ThemeExtension<CtrimColors> {
  const CtrimColors({required this.gold});

  final Color gold;

  static const CtrimColors light = CtrimColors(gold: CtrimPalette.gold);
  static const CtrimColors dark = CtrimColors(gold: CtrimPalette.goldOnDark);

  @override
  CtrimColors copyWith({Color? gold}) {
    return CtrimColors(gold: gold ?? this.gold);
  }

  @override
  CtrimColors lerp(ThemeExtension<CtrimColors>? other, double t) {
    if (other is! CtrimColors) return this;
    return CtrimColors(gold: Color.lerp(gold, other.gold, t) ?? gold);
  }
}

/// Warm editorial [ThemeData] for light and charcoal dark.
abstract final class AppTheme {
  static ThemeData light() => _build(Brightness.light);

  static ThemeData dark() => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final seed = ColorScheme.fromSeed(
      seedColor: CtrimPalette.navy,
      brightness: brightness,
    );

    final primary = isLight ? CtrimPalette.navy : CtrimPalette.navyOnDark;
    final tertiary = isLight ? CtrimPalette.gold : CtrimPalette.goldOnDark;

    final colorScheme = seed.copyWith(
      primary: primary,
      onPrimary: isLight ? Colors.white : CtrimPalette.navy,
      primaryContainer:
          isLight ? const Color(0xFFD6E0EC) : const Color(0xFF243B55),
      onPrimaryContainer: isLight ? CtrimPalette.navy : const Color(0xFFE8EEF5),
      secondary: isLight ? const Color(0xFF5C5346) : const Color(0xFFD6CFC4),
      onSecondary: isLight ? Colors.white : CtrimPalette.canvasDark,
      secondaryContainer:
          isLight ? const Color(0xFFEDE8E0) : const Color(0xFF3F3A34),
      onSecondaryContainer:
          isLight ? const Color(0xFF2C2822) : const Color(0xFFF0EBE3),
      tertiary: tertiary,
      onTertiary: isLight ? Colors.white : const Color(0xFF3D2E0A),
      tertiaryContainer:
          isLight ? const Color(0xFFF3E4C4) : const Color(0xFF4A3B16),
      onTertiaryContainer:
          isLight ? const Color(0xFF3D2E0A) : const Color(0xFFF8E7C0),
      surface: isLight ? CtrimPalette.canvasLight : CtrimPalette.canvasDark,
      onSurface: isLight ? CtrimPalette.textLight : CtrimPalette.textDark,
      surfaceContainerLowest: isLight ? Colors.white : const Color(0xFF141210),
      surfaceContainerLow:
          isLight ? const Color(0xFFF3F1EC) : const Color(0xFF221F1C),
      surfaceContainer:
          isLight ? const Color(0xFFEDEBE6) : CtrimPalette.panelDark,
      surfaceContainerHigh:
          isLight ? const Color(0xFFE7E5E0) : const Color(0xFF322F2B),
      surfaceContainerHighest:
          isLight ? const Color(0xFFE1DFDA) : const Color(0xFF3A3632),
      onSurfaceVariant:
          isLight ? const Color(0xFF57534E) : const Color(0xFFA8A29E),
      outline: isLight ? const Color(0xFFD6D3D1) : const Color(0xFF57534E),
      outlineVariant:
          isLight ? CtrimPalette.borderLight : CtrimPalette.borderDark,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface:
          isLight ? CtrimPalette.textLight : CtrimPalette.canvasLight,
      onInverseSurface:
          isLight ? CtrimPalette.canvasLight : CtrimPalette.textLight,
      inversePrimary:
          isLight ? CtrimPalette.navyOnDark : CtrimPalette.navy,
      surfaceTint: primary,
    );

    final base = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      extensions: <ThemeExtension<dynamic>>[
        isLight ? CtrimColors.light : CtrimColors.dark,
      ],
    );

    final sans = GoogleFonts.plusJakartaSansTextTheme(base.textTheme).apply(
      bodyColor: colorScheme.onSurface,
      displayColor: colorScheme.onSurface,
    );
    final serif = GoogleFonts.sourceSerif4TextTheme(base.textTheme);
    final textTheme = sans.copyWith(
      displayLarge: serif.displayLarge?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      displayMedium: serif.displayMedium?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      displaySmall: serif.displaySmall?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
      headlineLarge: serif.headlineLarge?.copyWith(
        color: colorScheme.onSurface,
        fontWeight: FontWeight.w600,
      ),
    );

    final shape16 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
    );
    final shape20 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
    );
    final shape28 = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(28),
    );

    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: textTheme,
      splashFactory: kIsWeb ? NoSplash.splashFactory : base.splashFactory,
      // Quiet desktop / web hover — soft primary wash, not loud Material ink.
      hoverColor: colorScheme.primary.withValues(alpha: 0.04),
      highlightColor: colorScheme.primary.withValues(alpha: 0.06),
      focusColor: colorScheme.primary.withValues(alpha: 0.08),
      scrollbarTheme: ScrollbarThemeData(
        thickness: const WidgetStatePropertyAll(6),
        radius: const Radius.circular(8),
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.dragged) ||
              states.contains(WidgetState.hovered)) {
            return colorScheme.onSurfaceVariant.withValues(alpha: 0.55);
          }
          return colorScheme.onSurfaceVariant.withValues(alpha: 0.35);
        }),
        trackColor: WidgetStatePropertyAll(
          colorScheme.outlineVariant.withValues(alpha: 0.35),
        ),
        trackBorderColor: const WidgetStatePropertyAll(Colors.transparent),
        crossAxisMargin: 2,
        mainAxisMargin: 4,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: colorScheme.surfaceTint,
        elevation: 0,
        scrolledUnderElevation: 0.5,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: shape16.copyWith(
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        margin: EdgeInsets.zero,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          elevation: 0,
          shape: shape16,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          textStyle:
              textTheme.labelLarge?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0,
          shape: shape16,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          shape: shape16,
          side: BorderSide(color: colorScheme.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: shape16,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        constraints: const BoxConstraints(
          maxWidth: ResponsiveLayout.reviewDialogMaxWidth,
        ),
        shape: shape28,
        clipBehavior: Clip.antiAlias,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        constraints: const BoxConstraints(
          maxWidth: ResponsiveLayout.desktopContentMaxWidth,
        ),
        showDragHandle: true,
      ),
      navigationRailTheme: NavigationRailThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        selectedIconTheme: IconThemeData(color: colorScheme.primary),
        unselectedIconTheme: IconThemeData(color: colorScheme.onSurfaceVariant),
        selectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelTextStyle: textTheme.labelMedium?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        elevation: 2,
        shape: shape20,
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
        space: 1,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        textColor: colorScheme.onSurface,
        shape: shape16,
      ),
    );
  }
}
