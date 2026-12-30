import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/models/devotional_plan.dart';
import 'package:ctrim_app/utility/devotional_london_date.dart';
import 'package:ctrim_app/utility/devotional_session_cache.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(DevotionalSessionCache.resetForTesting);

  final today = DevotionalLondonDate.todayIso();
  final plan = DevotionalPlan(
    startBookIndex: 42,
    startChapter: 13,
    startDate: today,
  );
  final member = DevotionalMember(
    userId: 'u1',
    authId: 'auth-1',
    optedInAt: DateTime.utc(2026, 12, 1),
  );
  final day = DevotionalDay(
    date: today,
    bookIndex: 42,
    chapter: 13,
    bookName: 'John',
  );

  void seedWeek() {
    DevotionalSessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    DevotionalSessionCache.pruneToWindow(today);
    DevotionalSessionCache.putPlan(plan);
    DevotionalSessionCache.putMember(member);
    DevotionalSessionCache.putCanStart(true);
    DevotionalSessionCache.putDays(
      {
        for (final date in DevotionalLondonDate.recentWindow(today: today))
          date: DevotionalDay(
            date: date,
            bookIndex: 42,
            chapter: 13,
            bookName: 'John',
          ),
      },
      today: today,
    );
    DevotionalSessionCache.putDay(today, day);
    DevotionalSessionCache.putJournal(date: today, journal: null);
    DevotionalSessionCache.putProgress(const {}, today: today);
  }

  test('a snapshot stays empty until the viewer is bound', () {
    DevotionalSessionCache.putPlan(plan);
    expect(
      DevotionalSessionCache.pageSnapshot(openDate: today, today: today),
      isNull,
    );
  });

  test('an opted-in week can paint today from the cache', () {
    seedWeek();
    final snapshot = DevotionalSessionCache.pageSnapshot(
      openDate: today,
      today: today,
    );
    expect(snapshot, isNotNull);
    expect(snapshot!.optedIn, isTrue);
    expect(snapshot.day?.reference, 'John 13');
    expect(snapshot.recentDays, hasLength(8));
  });

  test('a later date still needs its own journal before it can paint', () {
    seedWeek();
    final yesterday = DevotionalLondonDate.addDays(today, -1);
    expect(
      DevotionalSessionCache.pageSnapshot(openDate: yesterday, today: today),
      isNull,
    );
    DevotionalSessionCache.putJournal(date: yesterday, journal: null);
    expect(
      DevotionalSessionCache.pageSnapshot(openDate: yesterday, today: today),
      isNotNull,
    );
  });

  test('changing account drops the previous notes', () {
    seedWeek();
    DevotionalSessionCache.putJournal(
      date: today,
      journal: DevotionalJournalEntry(
        date: today,
        body: const [
          {'insert': 'Private\n'},
        ],
      ),
    );
    DevotionalSessionCache.bindViewer(authId: 'auth-2', userId: 'u2');
    expect(
      DevotionalSessionCache.pageSnapshot(openDate: today, today: today),
      isNull,
    );
    expect(DevotionalSessionCache.member, isNull);
  });

  test('dates outside the late window are dropped', () {
    seedWeek();
    final later = DevotionalLondonDate.addDays(today, 8);
    DevotionalSessionCache.pruneToWindow(later);
    expect(
      DevotionalSessionCache.pageSnapshot(openDate: today, today: later),
      isNull,
    );
  });

  test('a new London day clears the previous week paint', () {
    seedWeek();
    final tomorrow = DevotionalLondonDate.addDays(today, 1);
    DevotionalSessionCache.pruneToWindow(tomorrow);
    expect(
      DevotionalSessionCache.pageSnapshot(openDate: tomorrow, today: tomorrow),
      isNull,
    );
  });
}
