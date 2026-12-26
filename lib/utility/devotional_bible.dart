/// One book in the Protestant 66-book order used by the church reading plan.
class DevotionalBook {
  const DevotionalBook({
    required this.index,
    required this.name,
    required this.usfm,
    required this.chapterCount,
    this.gatewayName,
  });

  /// Zero-based index in Bible order.
  final int index;
  final String name;
  final String usfm;
  final int chapterCount;

  /// Bible Gateway search name when it differs from [name].
  final String? gatewayName;

  String get searchName => gatewayName ?? name;
}

/// One church chapter: a full book chapter.
class DevotionalChapter {
  const DevotionalChapter({
    required this.bookIndex,
    required this.chapter,
  });

  final int bookIndex;
  final int chapter;

  DevotionalBook get book => DevotionalBible.books[bookIndex];

  String get reference {
    final label = book.name == 'Psalms' ? 'Psalm' : book.name;
    return '$label $chapter';
  }

  @override
  bool operator ==(Object other) =>
      other is DevotionalChapter &&
      other.bookIndex == bookIndex &&
      other.chapter == chapter;

  @override
  int get hashCode => Object.hash(bookIndex, chapter);
}

/// Shared 66-book map for the daily chapter, YouVersion, and Bible Gateway.
class DevotionalBible {
  DevotionalBible._();

  static const List<DevotionalBook> books = [
    DevotionalBook(index: 0, name: 'Genesis', usfm: 'GEN', chapterCount: 50),
    DevotionalBook(index: 1, name: 'Exodus', usfm: 'EXO', chapterCount: 40),
    DevotionalBook(index: 2, name: 'Leviticus', usfm: 'LEV', chapterCount: 27),
    DevotionalBook(index: 3, name: 'Numbers', usfm: 'NUM', chapterCount: 36),
    DevotionalBook(
        index: 4, name: 'Deuteronomy', usfm: 'DEU', chapterCount: 34),
    DevotionalBook(index: 5, name: 'Joshua', usfm: 'JOS', chapterCount: 24),
    DevotionalBook(index: 6, name: 'Judges', usfm: 'JDG', chapterCount: 21),
    DevotionalBook(index: 7, name: 'Ruth', usfm: 'RUT', chapterCount: 4),
    DevotionalBook(index: 8, name: '1 Samuel', usfm: '1SA', chapterCount: 31),
    DevotionalBook(index: 9, name: '2 Samuel', usfm: '2SA', chapterCount: 24),
    DevotionalBook(index: 10, name: '1 Kings', usfm: '1KI', chapterCount: 22),
    DevotionalBook(index: 11, name: '2 Kings', usfm: '2KI', chapterCount: 25),
    DevotionalBook(
        index: 12, name: '1 Chronicles', usfm: '1CH', chapterCount: 29),
    DevotionalBook(
        index: 13, name: '2 Chronicles', usfm: '2CH', chapterCount: 36),
    DevotionalBook(index: 14, name: 'Ezra', usfm: 'EZR', chapterCount: 10),
    DevotionalBook(index: 15, name: 'Nehemiah', usfm: 'NEH', chapterCount: 13),
    DevotionalBook(index: 16, name: 'Esther', usfm: 'EST', chapterCount: 10),
    DevotionalBook(index: 17, name: 'Job', usfm: 'JOB', chapterCount: 42),
    DevotionalBook(
      index: 18,
      name: 'Psalms',
      usfm: 'PSA',
      chapterCount: 150,
      gatewayName: 'Psalm',
    ),
    DevotionalBook(index: 19, name: 'Proverbs', usfm: 'PRO', chapterCount: 31),
    DevotionalBook(
        index: 20, name: 'Ecclesiastes', usfm: 'ECC', chapterCount: 12),
    DevotionalBook(
      index: 21,
      name: 'Song of Songs',
      usfm: 'SNG',
      chapterCount: 8,
      gatewayName: 'Song of Solomon',
    ),
    DevotionalBook(index: 22, name: 'Isaiah', usfm: 'ISA', chapterCount: 66),
    DevotionalBook(index: 23, name: 'Jeremiah', usfm: 'JER', chapterCount: 52),
    DevotionalBook(
        index: 24, name: 'Lamentations', usfm: 'LAM', chapterCount: 5),
    DevotionalBook(index: 25, name: 'Ezekiel', usfm: 'EZK', chapterCount: 48),
    DevotionalBook(index: 26, name: 'Daniel', usfm: 'DAN', chapterCount: 12),
    DevotionalBook(index: 27, name: 'Hosea', usfm: 'HOS', chapterCount: 14),
    DevotionalBook(index: 28, name: 'Joel', usfm: 'JOL', chapterCount: 3),
    DevotionalBook(index: 29, name: 'Amos', usfm: 'AMO', chapterCount: 9),
    DevotionalBook(index: 30, name: 'Obadiah', usfm: 'OBA', chapterCount: 1),
    DevotionalBook(index: 31, name: 'Jonah', usfm: 'JON', chapterCount: 4),
    DevotionalBook(index: 32, name: 'Micah', usfm: 'MIC', chapterCount: 7),
    DevotionalBook(index: 33, name: 'Nahum', usfm: 'NAM', chapterCount: 3),
    DevotionalBook(index: 34, name: 'Habakkuk', usfm: 'HAB', chapterCount: 3),
    DevotionalBook(index: 35, name: 'Zephaniah', usfm: 'ZEP', chapterCount: 3),
    DevotionalBook(index: 36, name: 'Haggai', usfm: 'HAG', chapterCount: 2),
    DevotionalBook(index: 37, name: 'Zechariah', usfm: 'ZEC', chapterCount: 14),
    DevotionalBook(index: 38, name: 'Malachi', usfm: 'MAL', chapterCount: 4),
    DevotionalBook(index: 39, name: 'Matthew', usfm: 'MAT', chapterCount: 28),
    DevotionalBook(index: 40, name: 'Mark', usfm: 'MRK', chapterCount: 16),
    DevotionalBook(index: 41, name: 'Luke', usfm: 'LUK', chapterCount: 24),
    DevotionalBook(index: 42, name: 'John', usfm: 'JHN', chapterCount: 21),
    DevotionalBook(index: 43, name: 'Acts', usfm: 'ACT', chapterCount: 28),
    DevotionalBook(index: 44, name: 'Romans', usfm: 'ROM', chapterCount: 16),
    DevotionalBook(
        index: 45, name: '1 Corinthians', usfm: '1CO', chapterCount: 16),
    DevotionalBook(
        index: 46, name: '2 Corinthians', usfm: '2CO', chapterCount: 13),
    DevotionalBook(index: 47, name: 'Galatians', usfm: 'GAL', chapterCount: 6),
    DevotionalBook(index: 48, name: 'Ephesians', usfm: 'EPH', chapterCount: 6),
    DevotionalBook(
        index: 49, name: 'Philippians', usfm: 'PHP', chapterCount: 4),
    DevotionalBook(index: 50, name: 'Colossians', usfm: 'COL', chapterCount: 4),
    DevotionalBook(
        index: 51, name: '1 Thessalonians', usfm: '1TH', chapterCount: 5),
    DevotionalBook(
        index: 52, name: '2 Thessalonians', usfm: '2TH', chapterCount: 3),
    DevotionalBook(index: 53, name: '1 Timothy', usfm: '1TI', chapterCount: 6),
    DevotionalBook(index: 54, name: '2 Timothy', usfm: '2TI', chapterCount: 4),
    DevotionalBook(index: 55, name: 'Titus', usfm: 'TIT', chapterCount: 3),
    DevotionalBook(index: 56, name: 'Philemon', usfm: 'PHM', chapterCount: 1),
    DevotionalBook(index: 57, name: 'Hebrews', usfm: 'HEB', chapterCount: 13),
    DevotionalBook(index: 58, name: 'James', usfm: 'JAS', chapterCount: 5),
    DevotionalBook(index: 59, name: '1 Peter', usfm: '1PE', chapterCount: 5),
    DevotionalBook(index: 60, name: '2 Peter', usfm: '2PE', chapterCount: 3),
    DevotionalBook(index: 61, name: '1 John', usfm: '1JN', chapterCount: 5),
    DevotionalBook(index: 62, name: '2 John', usfm: '2JN', chapterCount: 1),
    DevotionalBook(index: 63, name: '3 John', usfm: '3JN', chapterCount: 1),
    DevotionalBook(index: 64, name: 'Jude', usfm: 'JUD', chapterCount: 1),
    DevotionalBook(
        index: 65, name: 'Revelation', usfm: 'REV', chapterCount: 22),
  ];

  static DevotionalBook? bookByIndex(final int index) {
    if (index < 0 || index >= books.length) return null;
    return books[index];
  }

  static DevotionalChapter? parse({
    required final int bookIndex,
    required final int chapter,
  }) {
    final book = bookByIndex(bookIndex);
    if (book == null) return null;
    if (chapter < 1 || chapter > book.chapterCount) return null;
    return DevotionalChapter(bookIndex: bookIndex, chapter: chapter);
  }

  /// Next full chapter. After Revelation 22 the plan returns to Genesis 1.
  static DevotionalChapter next(final DevotionalChapter current) {
    final book = current.book;
    if (current.chapter < book.chapterCount) {
      return DevotionalChapter(
        bookIndex: current.bookIndex,
        chapter: current.chapter + 1,
      );
    }
    final nextIndex = current.bookIndex + 1;
    if (nextIndex >= books.length) {
      return const DevotionalChapter(bookIndex: 0, chapter: 1);
    }
    return DevotionalChapter(bookIndex: nextIndex, chapter: 1);
  }

  /// Chapter [steps] days after [start], wrapping after Revelation.
  static DevotionalChapter addDays(
    final DevotionalChapter start,
    final int steps,
  ) {
    var chapter = start;
    final count = steps < 0 ? 0 : steps;
    for (var i = 0; i < count; i++) {
      chapter = next(chapter);
    }
    return chapter;
  }
}
