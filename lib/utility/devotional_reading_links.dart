import 'devotional_bible.dart';

/// One outbound Bible translation chip.
class DevotionalTranslation {
  const DevotionalTranslation({
    required this.id,
    required this.chipLabel,
    required this.youVersionId,
    required this.youVersionAbbr,
    required this.bibleGatewayCode,
  });

  final String id;
  final String chipLabel;
  final int youVersionId;
  final String youVersionAbbr;
  final String bibleGatewayCode;
}

/// v1 link-out catalogue. Default chip is NIVUK.
class DevotionalReadingLinks {
  DevotionalReadingLinks._();

  static const String defaultTranslationId = 'nivuk';

  static const List<DevotionalTranslation> catalogue = [
    DevotionalTranslation(
      id: 'nivuk',
      chipLabel: 'NIVUK',
      youVersionId: 113,
      youVersionAbbr: 'NIVUK',
      bibleGatewayCode: 'NIVUK',
    ),
    DevotionalTranslation(
      id: 'nkjv',
      chipLabel: 'NKJV',
      youVersionId: 114,
      youVersionAbbr: 'NKJV',
      bibleGatewayCode: 'NKJV',
    ),
    DevotionalTranslation(
      id: 'nlt',
      chipLabel: 'NLT',
      youVersionId: 116,
      youVersionAbbr: 'NLT',
      bibleGatewayCode: 'NLT',
    ),
  ];

  static DevotionalTranslation byId(final String? id) {
    final wanted = (id ?? '').trim().toLowerCase();
    for (final row in catalogue) {
      if (row.id == wanted) return row;
    }
    return catalogue.first;
  }

  static String youVersionUrl({
    required DevotionalChapter chapter,
    required DevotionalTranslation translation,
  }) {
    return 'https://www.bible.com/bible/${translation.youVersionId}/'
        '${chapter.book.usfm}.${chapter.chapter}.${translation.youVersionAbbr}';
  }

  static String bibleGatewayUrl({
    required DevotionalChapter chapter,
    required DevotionalTranslation translation,
  }) {
    final search = Uri.encodeQueryComponent(
      '${chapter.book.searchName} ${chapter.chapter}',
    );
    return 'https://www.biblegateway.com/passage/?search=$search'
        '&version=${translation.bibleGatewayCode}';
  }
}
