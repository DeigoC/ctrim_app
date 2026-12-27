import 'package:ctrim_app/utility/devotional_journal_template.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the default document holds the five headings', () {
    final text = DevotionalJournalTemplate.defaultJson()
        .map((op) => op is Map ? op['insert'] : '')
        .join();
    for (final heading in DevotionalJournalTemplate.headings) {
      expect(text, contains(heading));
    }
  });

  test('submit stays blocked until the document changes', () {
    expect(
      DevotionalJournalTemplate.differsFromDefault(
        DevotionalJournalTemplate.defaultJson(),
      ),
      isFalse,
    );
    final changed = [
      ...DevotionalJournalTemplate.defaultJson(),
      {'insert': 'A note\n'},
    ];
    expect(DevotionalJournalTemplate.differsFromDefault(changed), isTrue);
  });

  test('Quill rewrite of the untouched headings still counts as unchanged', () {
    final rewritten =
        Document.fromJson(DevotionalJournalTemplate.defaultJson())
            .toDelta()
            .toJson();
    expect(rewritten, isNot(DevotionalJournalTemplate.defaultJson()));
    expect(DevotionalJournalTemplate.differsFromDefault(rewritten), isFalse);

    final typed = Document.fromJson([
      ...DevotionalJournalTemplate.defaultJson(),
      {'insert': 'A note\n'},
    ]).toDelta().toJson();
    expect(DevotionalJournalTemplate.differsFromDefault(typed), isTrue);
  });
}
