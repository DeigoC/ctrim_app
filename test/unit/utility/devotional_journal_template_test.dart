import 'package:ctrim_app/utility/devotional_journal_template.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const date = '2026-12-30';
  const chapter = 'John 13';

  List<dynamic> defaultBody() => DevotionalJournalTemplate.defaultJson(
        date: date,
        chapter: chapter,
      );

  test('the default document holds the five headings and that day’s starters',
      () {
    final ops = defaultBody();
    final text = ops.map((op) => op is Map ? op['insert'] : '').join();
    expect(text, contains(chapter));
    expect(text, contains(DevotionalJournalTemplate.formattedDate(date)));
    for (var i = 0; i < DevotionalJournalTemplate.headings.length; i++) {
      expect(text, contains(DevotionalJournalTemplate.headings[i]));
      expect(
        text,
        contains(
          DevotionalJournalTemplate.starterLine(date: date, sectionIndex: i),
        ),
      );
    }

    Map<String, dynamic>? attrsFor(String insert) {
      for (var i = 0; i < ops.length; i++) {
        final op = ops[i];
        if (op is! Map || op['insert'] != insert) continue;
        final next = i + 1 < ops.length ? ops[i + 1] : null;
        if (next is Map && next['insert'] == '\n') {
          return Map<String, dynamic>.from(next['attributes'] as Map? ?? {});
        }
      }
      return null;
    }

    expect(attrsFor(chapter), {'header': 1, 'align': 'center'});
    expect(
      attrsFor(DevotionalJournalTemplate.formattedDate(date)),
      {'align': 'right'},
    );
    for (var i = 0; i < DevotionalJournalTemplate.headings.length; i++) {
      expect(
        attrsFor(
          '${DevotionalJournalTemplate.headings[i]} (${DevotionalJournalTemplate.codes[i]})',
        ),
        {'header': 3},
      );
    }
  });

  test('the same London date always picks the same church-wide starters', () {
    for (var i = 0; i < DevotionalJournalTemplate.codes.length; i++) {
      expect(
        DevotionalJournalTemplate.starterLine(date: date, sectionIndex: i),
        DevotionalJournalTemplate.starterLine(date: date, sectionIndex: i),
      );
    }
    var other = '';
    for (var day = 1; day <= 28; day++) {
      final candidate = '2026-12-${day.toString().padLeft(2, '0')}';
      if (DevotionalJournalTemplate.starterLine(
            date: candidate,
            sectionIndex: 0,
          ) !=
          DevotionalJournalTemplate.starterLine(date: date, sectionIndex: 0)) {
        other = candidate;
        break;
      }
    }
    expect(other, isNotEmpty);
  });

  test('submit stays blocked until the document changes', () {
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        defaultBody(),
        date: date,
        chapter: chapter,
      ),
      isFalse,
    );
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        DevotionalJournalTemplate.legacyDefaultJson(),
        date: date,
        chapter: chapter,
      ),
      isFalse,
    );
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        DevotionalJournalTemplate.previousStarterJson(date: date),
        date: date,
        chapter: chapter,
      ),
      isFalse,
    );
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        DevotionalJournalTemplate.previousRightAlignedDateJson(
          date: date,
          chapter: chapter,
        ),
        date: date,
        chapter: chapter,
      ),
      isFalse,
    );
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        DevotionalJournalTemplate.previousLeftAlignedDateJson(
          date: date,
          chapter: chapter,
        ),
        date: date,
        chapter: chapter,
      ),
      isFalse,
    );
    final changed = [
      ...defaultBody(),
      {'insert': 'A note\n'},
    ];
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        changed,
        date: date,
        chapter: chapter,
      ),
      isTrue,
    );
  });

  test('Quill rewrite of the untouched template still counts as unchanged', () {
    final rewritten = Document.fromJson(defaultBody()).toDelta().toJson();
    expect(rewritten, isNot(defaultBody()));
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        rewritten,
        date: date,
        chapter: chapter,
      ),
      isFalse,
    );

    final typed = Document.fromJson([
      ...defaultBody(),
      {'insert': 'A note\n'},
    ]).toDelta().toJson();
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        typed,
        date: date,
        chapter: chapter,
      ),
      isTrue,
    );
  });

  test('an untouched heading-only draft opens on that day’s starters', () {
    expect(
      DevotionalJournalTemplate.openingBody(
        date: date,
        chapter: chapter,
        stored: DevotionalJournalTemplate.legacyDefaultJson(),
      ),
      defaultBody(),
    );
    expect(
      DevotionalJournalTemplate.openingBody(
        date: date,
        chapter: chapter,
        stored: DevotionalJournalTemplate.previousStarterJson(date: date),
      ),
      defaultBody(),
    );
    expect(
      DevotionalJournalTemplate.openingBody(
        date: date,
        chapter: chapter,
        stored: DevotionalJournalTemplate.previousRightAlignedDateJson(
          date: date,
          chapter: chapter,
        ),
      ),
      defaultBody(),
    );
    expect(
      DevotionalJournalTemplate.openingBody(
        date: date,
        chapter: chapter,
        stored: DevotionalJournalTemplate.previousLeftAlignedDateJson(
          date: date,
          chapter: chapter,
        ),
      ),
      defaultBody(),
    );
    final written = [
      ...DevotionalJournalTemplate.legacyDefaultJson(),
      {'insert': 'A note\n'},
    ];
    expect(
      DevotionalJournalTemplate.normalize(
        DevotionalJournalTemplate.openingBody(date: date, stored: written),
      ),
      DevotionalJournalTemplate.normalize(written),
    );
  });
}
