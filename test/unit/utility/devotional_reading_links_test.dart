import 'package:ctrim_app/utility/devotional_bible.dart';
import 'package:ctrim_app/utility/devotional_reading_links.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final john13 = DevotionalBible.parse(bookIndex: 42, chapter: 13)!;

  test('default chip is NIVUK', () {
    expect(
      DevotionalReadingLinks.byId(null).id,
      DevotionalReadingLinks.defaultTranslationId,
    );
    expect(DevotionalReadingLinks.byId('missing').chipLabel, 'NIVUK');
  });

  test('YouVersion and Bible Gateway URLs match the locked John 13 links', () {
    final nivuk = DevotionalReadingLinks.byId('nivuk');
    expect(
      DevotionalReadingLinks.youVersionUrl(
        chapter: john13,
        translation: nivuk,
      ),
      'https://www.bible.com/bible/113/JHN.13.NIVUK',
    );
    expect(
      DevotionalReadingLinks.bibleGatewayUrl(
        chapter: john13,
        translation: nivuk,
      ),
      'https://www.biblegateway.com/passage/?search=John+13&version=NIVUK',
    );
  });
}
