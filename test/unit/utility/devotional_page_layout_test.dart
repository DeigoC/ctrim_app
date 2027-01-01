import 'package:ctrim_app/utility/devotional_page_layout.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DevotionalPageLayout.sections', () {
    test('first paint keeps the chapter and an off reminder near the top', () {
      expect(
        DevotionalPageLayout.sections(
          openedChapter: false,
          reminderEnabled: false,
        ),
        [
          DevotionalPageSection.chapter,
          DevotionalPageSection.reminder,
          DevotionalPageSection.journal,
          DevotionalPageSection.recent,
        ],
      );
    });

    test('a set reminder sits at the bottom before the chapter is opened', () {
      expect(
        DevotionalPageLayout.sections(
          openedChapter: false,
          reminderEnabled: true,
        ),
        [
          DevotionalPageSection.chapter,
          DevotionalPageSection.journal,
          DevotionalPageSection.recent,
          DevotionalPageSection.reminder,
        ],
      );
    });

    test('opening the chapter brings notes up and parks the chapter last', () {
      expect(
        DevotionalPageLayout.sections(
          openedChapter: true,
          reminderEnabled: false,
        ),
        [
          DevotionalPageSection.journal,
          DevotionalPageSection.reminder,
          DevotionalPageSection.recent,
          DevotionalPageSection.chapter,
        ],
      );
    });

    test('opening the chapter with a set reminder parks both at the bottom',
        () {
      expect(
        DevotionalPageLayout.sections(
          openedChapter: true,
          reminderEnabled: true,
        ),
        [
          DevotionalPageSection.journal,
          DevotionalPageSection.recent,
          DevotionalPageSection.reminder,
          DevotionalPageSection.chapter,
        ],
      );
    });
  });
}
