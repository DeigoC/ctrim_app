/// Phone shell tabs hide while a hub list scrolls down, and return on the
/// way back up.
abstract final class ShellNavScroll {
  /// Extra list padding so the last hub item can sit above the phone pill.
  ///
  /// [bottomPadding] is the scaffold body inset (`extendBody` reports the
  /// pill height). Wide shells use the rail and return 0.
  static double listBottomInset({
    required bool wide,
    required double bottomPadding,
  }) =>
      wide ? 0 : bottomPadding;

  /// Stay visible while the list is still near the top.
  static const double topRevealPixels = 16;

  /// Short pages never hide the bar.
  static const double minScrollableExtent = 32;

  /// Next visibility after a user scroll or a metrics change.
  ///
  /// [scrollingTowardEnd] is a downward drag on a normal vertical list.
  /// [scrollingTowardStart] is the drag back toward the top.
  static bool visibleAfter({
    required bool currentlyVisible,
    required bool vertical,
    required double pixels,
    required double maxScrollExtent,
    required bool scrollingTowardEnd,
    required bool scrollingTowardStart,
  }) {
    if (!vertical) return currentlyVisible;
    if (maxScrollExtent < minScrollableExtent) return true;
    if (pixels <= topRevealPixels) return true;
    if (scrollingTowardStart) return true;
    if (scrollingTowardEnd) return false;
    return currentlyVisible;
  }
}
