import 'package:ctrim_app/utility/shell_nav_scroll.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ShellNavScroll.visibleAfter', () {
    test('ignores sideways section swipes', () {
      expect(
        ShellNavScroll.visibleAfter(
          currentlyVisible: true,
          vertical: false,
          pixels: 80,
          maxScrollExtent: 400,
          scrollingTowardEnd: true,
          scrollingTowardStart: false,
        ),
        isTrue,
      );
      expect(
        ShellNavScroll.visibleAfter(
          currentlyVisible: false,
          vertical: false,
          pixels: 80,
          maxScrollExtent: 400,
          scrollingTowardEnd: false,
          scrollingTowardStart: true,
        ),
        isFalse,
      );
    });

    test('keeps the bar on a short page', () {
      expect(
        ShellNavScroll.visibleAfter(
          currentlyVisible: false,
          vertical: true,
          pixels: 0,
          maxScrollExtent: 12,
          scrollingTowardEnd: true,
          scrollingTowardStart: false,
        ),
        isTrue,
      );
    });

    test('hides while scrolling down past the top', () {
      expect(
        ShellNavScroll.visibleAfter(
          currentlyVisible: true,
          vertical: true,
          pixels: 80,
          maxScrollExtent: 400,
          scrollingTowardEnd: true,
          scrollingTowardStart: false,
        ),
        isFalse,
      );
    });

    test('returns while scrolling back up', () {
      expect(
        ShellNavScroll.visibleAfter(
          currentlyVisible: false,
          vertical: true,
          pixels: 80,
          maxScrollExtent: 400,
          scrollingTowardEnd: false,
          scrollingTowardStart: true,
        ),
        isTrue,
      );
    });

    test('returns at the top of the list', () {
      expect(
        ShellNavScroll.visibleAfter(
          currentlyVisible: false,
          vertical: true,
          pixels: 8,
          maxScrollExtent: 400,
          scrollingTowardEnd: true,
          scrollingTowardStart: false,
        ),
        isTrue,
      );
    });

    test('holds the current state while the drag is idle', () {
      expect(
        ShellNavScroll.visibleAfter(
          currentlyVisible: false,
          vertical: true,
          pixels: 80,
          maxScrollExtent: 400,
          scrollingTowardEnd: false,
          scrollingTowardStart: false,
        ),
        isFalse,
      );
    });
  });

  group('ShellNavScroll.listBottomInset', () {
    test('uses the scaffold body inset on a phone', () {
      expect(
        ShellNavScroll.listBottomInset(wide: false, bottomPadding: 84),
        84,
      );
    });

    test('adds no extra inset on a wide shell', () {
      expect(
        ShellNavScroll.listBottomInset(wide: true, bottomPadding: 84),
        0,
      );
    });
  });
}
