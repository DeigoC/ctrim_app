import '../models/devotional_journal.dart';
import '../models/devotional_plan.dart';
import 'devotional_london_date.dart';

/// Session RAM for the signed-in journal week.
///
/// Off [AppContext] and Hive. Bound to one account so a later session cannot
/// paint the previous notes. Dates outside the late-log window are dropped.
abstract final class DevotionalSessionCache {
  static String _authId = '';
  static String _userId = '';
  static String _windowToday = '';

  static bool _planLoaded = false;
  static DevotionalPlan? _plan;
  static bool _memberLoaded = false;
  static DevotionalMember? _member;
  static bool _canStartLoaded = false;
  static bool _canStart = false;
  static bool _progressLoaded = false;
  static Map<String, DevotionalProgress> _progress = const {};
  static bool _windowDaysLoaded = false;
  static final Map<String, DevotionalDay?> _days = {};
  static final Set<String> _daysFetched = {};
  static final Map<String, DevotionalJournalEntry?> _journals = {};
  static final Set<String> _journalsFetched = {};

  static String get userId => _userId;

  static DevotionalMember? get member =>
      _member == null ? null : _copyMember(_member!);

  /// Clears the cache when the signed-in account changes.
  static void bindViewer({
    required String authId,
    required String userId,
  }) {
    final nextAuth = authId.trim();
    final nextUser = userId.trim();
    if (nextAuth.isEmpty || nextUser.isEmpty) {
      clear();
      return;
    }
    if (_authId == nextAuth && _userId == nextUser) return;
    clear();
    _authId = nextAuth;
    _userId = nextUser;
  }

  static void clear() {
    _authId = '';
    _userId = '';
    _windowToday = '';
    _planLoaded = false;
    _plan = null;
    _memberLoaded = false;
    _member = null;
    _canStartLoaded = false;
    _canStart = false;
    _progressLoaded = false;
    _progress = const {};
    _windowDaysLoaded = false;
    _days.clear();
    _daysFetched.clear();
    _journals.clear();
    _journalsFetched.clear();
  }

  static void resetForTesting() => clear();

  /// Drops dates that have left the late-log window for [today].
  static void pruneToWindow(String today) {
    if (_userId.isEmpty) return;
    final window = DevotionalLondonDate.recentWindow(today: today).toSet();
    if (_windowToday.isNotEmpty && _windowToday != today) {
      _progressLoaded = false;
      _progress = const {};
      _windowDaysLoaded = false;
    }
    _windowToday = today;
    _days.removeWhere((date, _) => !window.contains(date));
    _daysFetched.removeWhere((date) => !window.contains(date));
    _journals.removeWhere((date, _) => !window.contains(date));
    _journalsFetched.removeWhere((date) => !window.contains(date));
  }

  static void putPlan(DevotionalPlan? plan) {
    if (_userId.isEmpty) return;
    _planLoaded = true;
    _plan = plan == null ? null : _copyPlan(plan);
  }

  static void putMember(DevotionalMember? member) {
    if (_userId.isEmpty) return;
    _memberLoaded = true;
    _member = member == null ? null : _copyMember(member);
  }

  static void putCanStart(bool canStart) {
    if (_userId.isEmpty) return;
    _canStartLoaded = true;
    _canStart = canStart;
  }

  static void putDay(String date, DevotionalDay? day) {
    if (_userId.isEmpty || !_inWindow(date)) return;
    _daysFetched.add(date);
    _days[date] = day == null ? null : _copyDay(day);
  }

  static void putDays(Map<String, DevotionalDay> days,
      {required String today}) {
    if (_userId.isEmpty) return;
    pruneToWindow(today);
    final window = DevotionalLondonDate.recentWindow(today: today);
    for (final date in window) {
      putDay(date, days[date]);
    }
    _windowDaysLoaded = true;
  }

  static void putJournal({
    required String date,
    required DevotionalJournalEntry? journal,
  }) {
    if (_userId.isEmpty || !_inWindow(date)) return;
    _journalsFetched.add(date);
    _journals[date] = journal == null ? null : _copyJournal(journal);
  }

  static void putProgress(
    Map<String, DevotionalProgress> progress, {
    required String today,
  }) {
    if (_userId.isEmpty) return;
    pruneToWindow(today);
    final window = DevotionalLondonDate.recentWindow(today: today).toSet();
    _progress = {
      for (final entry in progress.entries)
        if (window.contains(entry.key)) entry.key: _copyProgress(entry.value),
    };
    _progressLoaded = true;
  }

  static void invalidateMember() {
    _memberLoaded = false;
    _member = null;
    _canStartLoaded = false;
  }

  /// Enough to paint [openDate] without the full-page load.
  static DevotionalPageSnapshot? pageSnapshot({
    required String openDate,
    required String today,
  }) {
    if (_userId.isEmpty || !_planLoaded || !_memberLoaded) return null;
    pruneToWindow(today);
    final optedIn = _member?.optedIn == true;
    if (!optedIn) {
      if (!_canStartLoaded) return null;
      return DevotionalPageSnapshot(
        canStart: _canStart,
        member: _member == null ? null : _copyMember(_member!),
        plan: _plan == null ? null : _copyPlan(_plan!),
        day: null,
        journal: null,
        progress: const {},
        recentDays: const {},
        openDate: openDate,
      );
    }
    if (!_daysFetched.contains(openDate) ||
        !_journalsFetched.contains(openDate) ||
        !_progressLoaded ||
        !_windowDaysLoaded) {
      return null;
    }
    return DevotionalPageSnapshot(
      canStart: _canStartLoaded ? _canStart : true,
      member: _copyMember(_member!),
      plan: _plan == null ? null : _copyPlan(_plan!),
      day: _days[openDate] == null ? null : _copyDay(_days[openDate]!),
      journal: _journals[openDate] == null
          ? null
          : _copyJournal(_journals[openDate]!),
      progress: {
        for (final entry in _progress.entries)
          entry.key: _copyProgress(entry.value),
      },
      recentDays: {
        for (final entry in _days.entries)
          if (entry.value != null) entry.key: _copyDay(entry.value!),
      },
      openDate: openDate,
    );
  }

  static bool _inWindow(String date) {
    if (_windowToday.isEmpty) {
      return DevotionalLondonDate.inLateWindow(date);
    }
    return DevotionalLondonDate.inLateWindow(date, today: _windowToday);
  }

  static DevotionalPlan _copyPlan(DevotionalPlan plan) {
    return DevotionalPlan(
      startBookIndex: plan.startBookIndex,
      startChapter: plan.startChapter,
      startDate: plan.startDate,
      timezone: plan.timezone,
      currentBookIndex: plan.currentBookIndex,
      currentChapter: plan.currentChapter,
      currentDate: plan.currentDate,
      updatedAt: plan.updatedAt,
    );
  }

  static DevotionalDay _copyDay(DevotionalDay day) {
    return DevotionalDay(
      date: day.date,
      bookIndex: day.bookIndex,
      chapter: day.chapter,
      bookName: day.bookName,
      timezone: day.timezone,
      writtenAt: day.writtenAt,
    );
  }

  static DevotionalMember _copyMember(DevotionalMember member) {
    return DevotionalMember(
      userId: member.userId,
      authId: member.authId,
      optedInAt: member.optedInAt,
      noteReaderAuthIds: member.noteReaderAuthIds,
      reminderEnabled: member.reminderEnabled,
      reminderTime: member.reminderTime,
    );
  }

  static DevotionalProgress _copyProgress(DevotionalProgress row) {
    return DevotionalProgress(
      date: row.date,
      startedAt: row.startedAt,
      submittedAt: row.submittedAt,
      updatedAt: row.updatedAt,
    );
  }

  static DevotionalJournalEntry _copyJournal(DevotionalJournalEntry entry) {
    return DevotionalJournalEntry(
      date: entry.date,
      body: entry.body.toList(),
      updatedAt: entry.updatedAt,
      submittedAt: entry.submittedAt,
    );
  }
}

/// Cached journal page fields for one London date.
class DevotionalPageSnapshot {
  const DevotionalPageSnapshot({
    required this.canStart,
    required this.member,
    required this.plan,
    required this.day,
    required this.journal,
    required this.progress,
    required this.recentDays,
    required this.openDate,
  });

  final bool canStart;
  final DevotionalMember? member;
  final DevotionalPlan? plan;
  final DevotionalDay? day;
  final DevotionalJournalEntry? journal;
  final Map<String, DevotionalProgress> progress;
  final Map<String, DevotionalDay> recentDays;
  final String openDate;

  bool get optedIn => member?.optedIn == true;
}
