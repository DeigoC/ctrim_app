import 'package:ctrim_app/utility/devotional_journal_template.dart';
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
}
