import 'package:cloud_firestore/cloud_firestore.dart';

import '../utility/devotional_bible.dart';
import '../utility/devotional_london_date.dart';

/// Church-wide reading-plan start. Stored at `devotional_plan/church`.
class DevotionalPlan {
  DevotionalPlan({
    required int startBookIndex,
    required int startChapter,
    required String startDate,
    String timezone = DevotionalLondonDate.timezoneName,
    int? currentBookIndex,
    int? currentChapter,
    String currentDate = '',
    DateTime? updatedAt,
  }) {
    _startBookIndex = startBookIndex;
    _startChapter = startChapter;
    _startDate = startDate.trim();
    _timezone = timezone.trim().isEmpty
        ? DevotionalLondonDate.timezoneName
        : timezone.trim();
    _currentBookIndex = currentBookIndex ?? startBookIndex;
    _currentChapter = currentChapter ?? startChapter;
    _currentDate = currentDate.trim();
    _updatedAt = updatedAt;
  }

  DevotionalPlan.fromMap(final Map<String, dynamic> data)
      : _startBookIndex = _asIntValue(data['StartBookIndex']),
        _startChapter = _asIntValue(data['StartChapter'], fallback: 1),
        _startDate = (data['StartDate'] as String? ?? '').trim(),
        _timezone = ((data['Timezone'] as String?) ?? '').trim().isEmpty
            ? DevotionalLondonDate.timezoneName
            : (data['Timezone'] as String).trim(),
        _currentBookIndex = _asIntValue(
          data['CurrentBookIndex'] ?? data['StartBookIndex'],
        ),
        _currentChapter = _asIntValue(
          data['CurrentChapter'] ?? data['StartChapter'],
          fallback: 1,
        ),
        _currentDate = (data['CurrentDate'] as String? ?? '').trim(),
        _updatedAt = _parseDateTime(data['UpdatedAt']);

  late int _startBookIndex;
  late int _startChapter;
  late String _startDate;
  late String _timezone;
  late int _currentBookIndex;
  late int _currentChapter;
  late String _currentDate;
  DateTime? _updatedAt;

  int get startBookIndex => _startBookIndex;
  int get startChapter => _startChapter;
  String get startDate => _startDate;
  String get timezone => _timezone;
  int get currentBookIndex => _currentBookIndex;
  int get currentChapter => _currentChapter;
  String get currentDate => _currentDate;
  DateTime? get updatedAt => _updatedAt;

  bool get hasStart =>
      DevotionalBible.parse(
            bookIndex: _startBookIndex,
            chapter: _startChapter,
          ) !=
          null &&
      DevotionalLondonDate.parseIso(_startDate) != null;

  DevotionalChapter? get startChapterRef => DevotionalBible.parse(
        bookIndex: _startBookIndex,
        chapter: _startChapter,
      );

  Map<String, dynamic> toJson() => {
        'StartBookIndex': _startBookIndex,
        'StartChapter': _startChapter,
        'StartDate': _startDate,
        'Timezone': _timezone,
        'CurrentBookIndex': _currentBookIndex,
        'CurrentChapter': _currentChapter,
        'CurrentDate': _currentDate,
        if (_updatedAt != null) 'UpdatedAt': Timestamp.fromDate(_updatedAt!),
      };
}

int _asIntValue(final dynamic value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse('$value') ?? fallback;
}

DateTime? _parseDateTime(final dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}

/// One stored church chapter for a London date. `devotional_days/{date}`.
class DevotionalDay {
  DevotionalDay({
    required String date,
    required int bookIndex,
    required int chapter,
    String bookName = '',
    String timezone = DevotionalLondonDate.timezoneName,
    DateTime? writtenAt,
  }) {
    _date = date.trim();
    _bookIndex = bookIndex;
    _chapter = chapter;
    _bookName = bookName.trim();
    _timezone = timezone.trim().isEmpty
        ? DevotionalLondonDate.timezoneName
        : timezone.trim();
    _writtenAt = writtenAt;
  }

  DevotionalDay.fromMap(final String id, final Map<String, dynamic> data)
      : _date = ((data['Date'] as String?) ?? id).trim(),
        _bookIndex = _asIntValue(data['BookIndex']),
        _chapter = _asIntValue(data['Chapter'], fallback: 1),
        _bookName = (data['BookName'] as String? ?? '').trim(),
        _timezone = ((data['Timezone'] as String?) ?? '').trim().isEmpty
            ? DevotionalLondonDate.timezoneName
            : (data['Timezone'] as String).trim(),
        _writtenAt = _parseDateTime(data['WrittenAt']);

  late String _date;
  late int _bookIndex;
  late int _chapter;
  late String _bookName;
  late String _timezone;
  DateTime? _writtenAt;

  String get date => _date;
  int get bookIndex => _bookIndex;
  int get chapter => _chapter;
  String get bookName => _bookName;
  String get timezone => _timezone;
  DateTime? get writtenAt => _writtenAt;

  DevotionalChapter? get chapterRef => DevotionalBible.parse(
        bookIndex: _bookIndex,
        chapter: _chapter,
      );

  String get reference =>
      chapterRef?.reference ??
      (_bookName.isEmpty ? '' : '$_bookName $_chapter');

  Map<String, dynamic> toJson() => {
        'Date': _date,
        'BookIndex': _bookIndex,
        'Chapter': _chapter,
        'BookName': _bookName.isEmpty
            ? (DevotionalBible.bookByIndex(_bookIndex)?.name ?? '')
            : _bookName,
        'Timezone': _timezone,
        if (_writtenAt != null) 'WrittenAt': Timestamp.fromDate(_writtenAt!),
      };
}
