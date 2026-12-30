import 'package:ctrim_app/utility/devotional_journal_template.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const date = '2026-12-30';

  test('the default document holds the five headings and that day’s starters',
      () {
    final text = DevotionalJournalTemplate.defaultJson(date: date)
        .map((op) => op is Map ? op['insert'] : '')
        .join();
    for (var i = 0; i < DevotionalJournalTemplate.headings.length; i++) {
      expect(text, contains(DevotionalJournalTemplate.headings[i]));
      expect(
        text,
        contains(
          DevotionalJournalTemplate.starterLine(date: date, sectionIndex: i),
        ),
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
        DevotionalJournalTemplate.defaultJson(date: date),
        date: date,
      ),
      isFalse,
    );
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        DevotionalJournalTemplate.legacyDefaultJson(),
        date: date,
      ),
      isFalse,
    );
    final changed = [
      ...DevotionalJournalTemplate.defaultJson(date: date),
      {'insert': 'A note\n'},
    ];
    expect(
      DevotionalJournalTemplate.differsFromDefault(changed, date: date),
      isTrue,
    );
  });

  test('Quill rewrite of the untouched template still counts as unchanged', () {
    final rewritten =
        Document.fromJson(DevotionalJournalTemplate.defaultJson(date: date))
            .toDelta()
            .toJson();
    expect(rewritten, isNot(DevotionalJournalTemplate.defaultJson(date: date)));
    expect(
      DevotionalJournalTemplate.differsFromDefault(rewritten, date: date),
      isFalse,
    );

    final typed = Document.fromJson([
      ...DevotionalJournalTemplate.defaultJson(date: date),
      {'insert': 'A note\n'},
    ]).toDelta().toJson();
    expect(
      DevotionalJournalTemplate.differsFromDefault(typed, date: date),
      isTrue,
    );
  });

  test('an untouched heading-only draft opens on that day’s starters', () {
    expect(
      DevotionalJournalTemplate.openingBody(
        date: date,
        stored: DevotionalJournalTemplate.legacyDefaultJson(),
      ),
      DevotionalJournalTemplate.defaultJson(date: date),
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
