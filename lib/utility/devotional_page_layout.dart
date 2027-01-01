/// Card order on the devotionals writing page.
class DevotionalPageLayout {
  DevotionalPageLayout._();

  /// Chapter, notes, then the late-log week.
  ///
  /// After [openedChapter], notes come first and the chapter card sits last.
  /// The daily reminder lives on Devotionals Overview.
  static List<DevotionalPageSection> sections({
    required bool openedChapter,
  }) {
    if (openedChapter) {
      return const [
        DevotionalPageSection.journal,
        DevotionalPageSection.recent,
        DevotionalPageSection.chapter,
      ];
    }
    return const [
      DevotionalPageSection.chapter,
      DevotionalPageSection.journal,
      DevotionalPageSection.recent,
    ];
  }

  static String orderKey({
    required bool openedChapter,
  }) {
    return sections(openedChapter: openedChapter)
        .map((section) => section.name)
        .join('-');
  }
}

enum DevotionalPageSection {
  chapter,
  journal,
  recent,
}
