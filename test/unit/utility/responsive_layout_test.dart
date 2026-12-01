import 'package:ctrim_app/utility/responsive_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ResponsiveLayout.isWideScreen', () {
    test('stays compact on phone portrait widths', () {
      expect(ResponsiveLayout.isWideScreen(390), isFalse);
      expect(ResponsiveLayout.isWideScreen(ResponsiveLayout.tablet - 1),
          isFalse);
    });

    test('turns on for smaller tablets and laptop windows', () {
      expect(ResponsiveLayout.isWideScreen(ResponsiveLayout.tablet), isTrue);
      expect(ResponsiveLayout.isWideScreen(744), isTrue); // iPad Mini portrait
      expect(ResponsiveLayout.isWideScreen(768), isTrue); // iPad portrait
      expect(ResponsiveLayout.isWideScreen(900), isTrue);
    });
  });

  group('ResponsiveLayout.maxContentWidth', () {
    test('caps from the tablet breakpoint upward', () {
      expect(
        ResponsiveLayout.maxContentWidth(ResponsiveLayout.tablet),
        ResponsiveLayout.tabletContentMaxWidth,
      );
      expect(
        ResponsiveLayout.maxContentWidth(ResponsiveLayout.desktop),
        ResponsiveLayout.desktopContentMaxWidth,
      );
    });
  });
}
