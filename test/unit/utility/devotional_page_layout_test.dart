import 'package:ctrim_app/utility/devotional_page_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevotionalPageLayout.sections', () {
    test('first paint keeps the chapter above the notes', () {
      expect(
        DevotionalPageLayout.sections(openedChapter: false),
        [
          DevotionalPageSection.chapter,
          DevotionalPageSection.journal,
          DevotionalPageSection.recent,
        ],
      );
    });

    test('opening the chapter brings notes up and parks the chapter last', () {
      expect(
        DevotionalPageLayout.sections(openedChapter: true),
        [
          DevotionalPageSection.journal,
          DevotionalPageSection.recent,
          DevotionalPageSection.chapter,
        ],
      );
    });
  });
}
