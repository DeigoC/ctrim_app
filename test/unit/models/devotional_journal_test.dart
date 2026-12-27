import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/utility/devotional_journal_template.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an empty journal starts from the five-heading template', () {
    final entry = DevotionalJournalEntry(date: '2026-12-27');
    expect(entry.canSubmit, isFalse);
    expect(
      DevotionalJournalTemplate.differsFromDefault(entry.body),
      isFalse,
    );
  });

  test('submit is allowed once the body changes, then locks', () {
    final entry = DevotionalJournalEntry(date: '2026-12-27');
    entry.setBody([
      ...DevotionalJournalTemplate.defaultJson(),
      {'insert': 'A note\n'},
    ]);
    expect(entry.canSubmit, isTrue);
    final submitted = DevotionalJournalEntry(
      date: '2026-12-27',
      body: entry.body,
      submittedAt: DateTime.utc(2026, 12, 27, 18),
    );
    expect(submitted.submitted, isTrue);
    expect(submitted.canSubmit, isFalse);
    submitted.setBody(DevotionalJournalTemplate.defaultJson());
    expect(
      DevotionalJournalTemplate.differsFromDefault(submitted.body),
      isTrue,
    );
  });

  test('progress reports started and submitted without note text', () {
    final progress = DevotionalProgress.fromMap('2026-12-27', {
      'Date': '2026-12-27',
      'StartedAt': DateTime.utc(2026, 12, 27, 9),
    });
    expect(progress.started, isTrue);
    expect(progress.submitted, isFalse);
    expect(progress.toJson().containsKey('Body'), isFalse);
  });

  test('member stores listed-leader note readers', () {
    final member = DevotionalMember.fromMap('u1', {
      'UserId': 'u1',
      'AuthID': 'auth-1',
      'NoteReaderAuthIds': ['auth-lead', 'auth-lead', ''],
    });
    expect(member.noteReaderAuthIds, ['auth-lead']);
    expect(member.toJson()['NoteReaderAuthIds'], ['auth-lead']);
  });

  test('member reminder defaults off and normalises the clock', () {
    final member = DevotionalMember.fromMap('u1', {
      'UserId': 'u1',
      'AuthID': 'auth-1',
      'ReminderEnabled': true,
      'ReminderTime': '8:05',
    });
    expect(member.reminderEnabled, isTrue);
    expect(member.reminderTime, '08:05');
    expect(
      DevotionalMember.fromMap('u1', {'AuthID': 'auth-1'}).reminderEnabled,
      isFalse,
    );
    expect(
      DevotionalMember.normalizeReminderTime('25:00'),
      DevotionalMember.defaultReminderTime,
    );
  });
}
