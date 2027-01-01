/// Card order on the devotionals writing page.
class DevotionalPageLayout {
  DevotionalPageLayout._();

  /// Chapter, reminder, notes, then the late-log week.
  ///
  /// After [openedChapter], notes come first and the chapter card sits last.
  /// A reminder that is already on sits at the bottom, above the chapter card
  /// once that chapter has been opened. An off reminder stays near the top.
  static List<DevotionalPageSection> sections({
    required bool openedChapter,
    required bool reminderEnabled,
  }) {
    final sections = <DevotionalPageSection>[];
    if (openedChapter) {
      sections.add(DevotionalPageSection.journal);
      if (!reminderEnabled) {
        sections.add(DevotionalPageSection.reminder);
      }
      sections.add(DevotionalPageSection.recent);
      if (reminderEnabled) {
        sections.add(DevotionalPageSection.reminder);
      }
      sections.add(DevotionalPageSection.chapter);
      return sections;
    }

    sections.add(DevotionalPageSection.chapter);
    if (!reminderEnabled) {
      sections.add(DevotionalPageSection.reminder);
    }
    sections.add(DevotionalPageSection.journal);
    sections.add(DevotionalPageSection.recent);
    if (reminderEnabled) {
      sections.add(DevotionalPageSection.reminder);
    }
    return sections;
  }

  static String orderKey({
    required bool openedChapter,
    required bool reminderEnabled,
  }) {
    return sections(
      openedChapter: openedChapter,
      reminderEnabled: reminderEnabled,
    ).map((section) => section.name).join('-');
  }
}

enum DevotionalPageSection {
  chapter,
  reminder,
  journal,
  recent,
}
