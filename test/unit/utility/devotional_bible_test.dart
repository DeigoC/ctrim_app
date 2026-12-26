import 'package:ctrim_app/utility/devotional_bible.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('John 13 is a valid chapter and names the reference', () {
    final chapter = DevotionalBible.parse(bookIndex: 42, chapter: 13);
    expect(chapter, isNotNull);
    expect(chapter!.reference, 'John 13');
    expect(chapter.book.usfm, 'JHN');
  });

  test('the next chapter stays in the book until the last chapter', () {
    final next = DevotionalBible.next(
      const DevotionalChapter(bookIndex: 42, chapter: 13),
    );
    expect(next.reference, 'John 14');
  });

  test('the last chapter of a book moves to chapter 1 of the next book', () {
    final next = DevotionalBible.next(
      const DevotionalChapter(bookIndex: 42, chapter: 21),
    );
    expect(next.reference, 'Acts 1');
  });

  test('Revelation 22 wraps to Genesis 1', () {
    final next = DevotionalBible.next(
      const DevotionalChapter(bookIndex: 65, chapter: 22),
    );
    expect(next.reference, 'Genesis 1');
  });

  test('addDays walks one chapter per day', () {
    final start = DevotionalBible.parse(bookIndex: 42, chapter: 13)!;
    expect(DevotionalBible.addDays(start, 2).reference, 'John 15');
  });

  test('Psalms display as Psalm', () {
    final chapter = DevotionalBible.parse(bookIndex: 18, chapter: 23)!;
    expect(chapter.reference, 'Psalm 23');
    expect(chapter.book.searchName, 'Psalm');
  });
}
