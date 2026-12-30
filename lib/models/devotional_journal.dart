import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../utility/devotional_journal_template.dart';

/// Opt-in record at `devotional_members/{userId}`.
class DevotionalMember {
  DevotionalMember({
    required String userId,
    required String authId,
    DateTime? optedInAt,
    List<String>? noteReaderAuthIds,
    bool reminderEnabled = false,
    String reminderTime = defaultReminderTime,
  }) {
    _userId = userId.trim();
    _authId = authId.trim();
    _optedInAt = optedInAt;
    _noteReaderAuthIds = _copyIds(noteReaderAuthIds);
    _reminderEnabled = reminderEnabled;
    _reminderTime = normalizeReminderTime(reminderTime);
  }

  DevotionalMember.fromMap(final String id, final Map<String, dynamic> data)
      : _userId = ((data['UserId'] as String?) ?? id).trim(),
        _authId = (data['AuthID'] as String? ?? '').trim(),
        _optedInAt = _parseDateTime(data['OptedInAt']),
        _noteReaderAuthIds = _copyIds(data['NoteReaderAuthIds']),
        _reminderEnabled = data['ReminderEnabled'] == true,
        _reminderTime = normalizeReminderTime(data['ReminderTime']);

  static const String defaultReminderTime = '07:00';

  late String _userId;
  late String _authId;
  DateTime? _optedInAt;
  late List<String> _noteReaderAuthIds;
  late bool _reminderEnabled;
  late String _reminderTime;

  String get userId => _userId;
  String get authId => _authId;
  DateTime? get optedInAt => _optedInAt;
  List<String> get noteReaderAuthIds =>
      UnmodifiableListView(_noteReaderAuthIds);
  bool get optedIn => _optedInAt != null || _authId.isNotEmpty;
  bool get reminderEnabled => _reminderEnabled;
  String get reminderTime => _reminderTime;

  Map<String, dynamic> toJson() => {
        'UserId': _userId,
        'AuthID': _authId,
        if (_optedInAt != null) 'OptedInAt': Timestamp.fromDate(_optedInAt!),
        'NoteReaderAuthIds': _noteReaderAuthIds,
        'ReminderEnabled': _reminderEnabled,
        'ReminderTime': _reminderTime,
      };

  /// London `HH:mm`, or [defaultReminderTime] when the value is missing.
  static String normalizeReminderTime(final dynamic raw) {
    final text = raw?.toString().trim() ?? '';
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(text);
    if (match == null) return defaultReminderTime;
    final hour = int.tryParse(match.group(1)!) ?? -1;
    final minute = int.tryParse(match.group(2)!) ?? -1;
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      return defaultReminderTime;
    }
    return '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }

  static List<String> _copyIds(final dynamic raw) {
    if (raw is! List) return <String>[];
    final ids = <String>[];
    for (final item in raw) {
      final value = item?.toString().trim() ?? '';
      if (value.isNotEmpty && !ids.contains(value)) ids.add(value);
    }
    return ids;
  }
}

/// Started / submitted stamps without note text.
/// `devotional_members/{userId}/progress/{date}`.
class DevotionalProgress {
  DevotionalProgress({
    required String date,
    DateTime? startedAt,
    DateTime? submittedAt,
    DateTime? updatedAt,
  }) {
    _date = date.trim();
    _startedAt = startedAt;
    _submittedAt = submittedAt;
    _updatedAt = updatedAt;
  }

  DevotionalProgress.fromMap(final String id, final Map<String, dynamic> data)
      : _date = ((data['Date'] as String?) ?? id).trim(),
        _startedAt = _parseDateTime(data['StartedAt']),
        _submittedAt = _parseDateTime(data['SubmittedAt']),
        _updatedAt = _parseDateTime(data['UpdatedAt']);

  late String _date;
  DateTime? _startedAt;
  DateTime? _submittedAt;
  DateTime? _updatedAt;

  String get date => _date;
  DateTime? get startedAt => _startedAt;
  DateTime? get submittedAt => _submittedAt;
  DateTime? get updatedAt => _updatedAt;
  bool get submitted => _submittedAt != null;
  bool get started => _startedAt != null || submitted;

  Map<String, dynamic> toJson() => {
        'Date': _date,
        if (_startedAt != null) 'StartedAt': Timestamp.fromDate(_startedAt!),
        if (_submittedAt != null)
          'SubmittedAt': Timestamp.fromDate(_submittedAt!),
        if (_updatedAt != null) 'UpdatedAt': Timestamp.fromDate(_updatedAt!),
      };
}

/// Private Quill body for one plan date.
/// `devotional_members/{userId}/journals/{date}`.
class DevotionalJournalEntry {
  DevotionalJournalEntry({
    required String date,
    List<dynamic>? body,
    DateTime? updatedAt,
    DateTime? submittedAt,
  }) {
    _date = date.trim();
    _body = _copyBody(body, date: _date);
    _updatedAt = updatedAt;
    _submittedAt = submittedAt;
  }

  DevotionalJournalEntry.fromMap(
    final String id,
    final Map<String, dynamic> data,
  )   : _date = ((data['Date'] as String?) ?? id).trim(),
        _body = _copyBody(
          data['Body'],
          date: ((data['Date'] as String?) ?? id).trim(),
        ),
        _updatedAt = _parseDateTime(data['UpdatedAt']),
        _submittedAt = _parseDateTime(data['SubmittedAt']);

  late String _date;
  late List<dynamic> _body;
  DateTime? _updatedAt;
  DateTime? _submittedAt;

  String get date => _date;
  List<dynamic> get body => UnmodifiableListView(_body);
  DateTime? get updatedAt => _updatedAt;
  DateTime? get submittedAt => _submittedAt;
  bool get submitted => _submittedAt != null;

  bool get canSubmit =>
      !submitted &&
      DevotionalJournalTemplate.differsFromDefault(_body, date: _date);

  void setBody(final List<dynamic> value) {
    if (submitted) return;
    _body = _copyBody(value, date: _date);
  }

  Map<String, dynamic> toJson() => {
        'Date': _date,
        'Body': _body,
        if (_updatedAt != null) 'UpdatedAt': Timestamp.fromDate(_updatedAt!),
        if (_submittedAt != null)
          'SubmittedAt': Timestamp.fromDate(_submittedAt!),
      };

  static List<dynamic> _copyBody(final dynamic raw, {required String date}) {
    if (raw is! List || raw.isEmpty) {
      return DevotionalJournalTemplate.defaultJson(date: date);
    }
    final copy = <dynamic>[];
    for (final item in raw) {
      if (item is Map) {
        copy.add(Map<String, dynamic>.from(item));
      }
    }
    if (copy.isEmpty) {
      return DevotionalJournalTemplate.defaultJson(date: date);
    }
    return copy;
  }
}

DateTime? _parseDateTime(final dynamic value) {
  if (value == null) return null;
  if (value is Timestamp) return value.toDate();
  if (value is DateTime) return value;
  return null;
}
