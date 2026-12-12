import 'dart:collection';

import 'package:cloud_firestore/cloud_firestore.dart';

/// Calendar dates for season bounds. Firestore stores `yyyy-MM-dd` so a
/// London offset cannot move the day. [LastFillAt] stays a timestamp.
class SeasonProgrammeDates {
  static DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  static DateTime addDays(DateTime date, int days) {
    final day = dateOnly(date);
    return DateTime(day.year, day.month, day.day + days);
  }

  static String format(DateTime value) {
    final day = dateOnly(value);
    final year = day.year.toString().padLeft(4, '0');
    final month = day.month.toString().padLeft(2, '0');
    final dayText = day.day.toString().padLeft(2, '0');
    return '$year-$month-$dayText';
  }

  /// Accepts `yyyy-MM-dd`, a [DateTime], or a [Timestamp] (read as its UTC day).
  static DateTime? parse(dynamic value) {
    if (value == null) return null;
    if (value is DateTime) return dateOnly(value);
    if (value is Timestamp) {
      final utc = value.toDate().toUtc();
      return DateTime(utc.year, utc.month, utc.day);
    }
    if (value is String) return _parseIso(value);
    return null;
  }

  static DateTime? _parseIso(String raw) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(raw.trim());
    if (match == null) return null;
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final date = DateTime(year, month, day);
    if (date.year != year || date.month != month || date.day != day) {
      return null;
    }
    return date;
  }
}

/// One recurring service inside a package or a season.
///
/// [postTagId] is the identity. A second line with the same tag is dropped
/// when the parent list is set. [enabled] on a package means the wizard
/// starts with the line ticked. On a season it means the cron may create dates.
class SeasonProgrammeLine {
  SeasonProgrammeLine({
    required String postTagId,
    String? containerTemplateId,
    String dayTemplateId = '',
    Iterable<int> daysOfWeek = const [],
    int horizonWeeks = defaultHorizonWeeks,
    bool enabled = true,
    String? eventTypePostId,
  }) {
    _postTagId = postTagId.trim();
    _containerTemplateId = _blankToNull(containerTemplateId);
    _dayTemplateId = dayTemplateId.trim();
    _daysOfWeek = _normalizeDays(daysOfWeek);
    _horizonWeeks = clampHorizonWeeks(horizonWeeks);
    _enabled = enabled;
    _eventTypePostId = _blankToNull(eventTypePostId);
  }

  SeasonProgrammeLine.fromMap(final Map<String, dynamic> data) {
    _postTagId = (data['PostTagId'] as String? ?? '').trim();
    _containerTemplateId = _blankToNull(data['ContainerTemplateId'] as String?);
    _dayTemplateId = (data['DayTemplateId'] as String? ?? '').trim();
    _daysOfWeek = _normalizeDays(data['DaysOfWeek']);
    _horizonWeeks = clampHorizonWeeks(data['HorizonWeeks']);
    _enabled = data['Enabled'] == true;
    _eventTypePostId = _blankToNull(data['EventTypePostId'] as String?);
  }

  static const int defaultHorizonWeeks = 4;
  static const int minHorizonWeeks = 1;
  static const int maxHorizonWeeks = 12;

  late String _postTagId;
  String? _containerTemplateId;
  late String _dayTemplateId;
  late List<int> _daysOfWeek;
  late int _horizonWeeks;
  late bool _enabled;
  String? _eventTypePostId;

  static int clampHorizonWeeks(final Object? raw) {
    final parsed =
        raw is num ? raw.toInt() : int.tryParse('$raw') ?? defaultHorizonWeeks;
    if (parsed < minHorizonWeeks) return minHorizonWeeks;
    if (parsed > maxHorizonWeeks) return maxHorizonWeeks;
    return parsed;
  }

  static List<int> _normalizeDays(final Object? raw) {
    final values = <int>{};
    if (raw is Iterable) {
      for (final entry in raw) {
        final day = entry is num ? entry.toInt() : int.tryParse('$entry');
        if (day == null || day < 1 || day > 7) continue;
        values.add(day);
      }
    }
    final days = values.toList()..sort();
    return days;
  }

  static String? _blankToNull(final String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return trimmed;
  }

  /// Package documents omit [eventTypePostId]. Season documents keep it.
  Map<String, Object?> toJson({bool includeEventTypePost = true}) {
    return {
      'PostTagId': _postTagId,
      if (_containerTemplateId != null)
        'ContainerTemplateId': _containerTemplateId,
      'DayTemplateId': _dayTemplateId,
      'DaysOfWeek': List<int>.from(_daysOfWeek),
      'HorizonWeeks': _horizonWeeks,
      'Enabled': _enabled,
      if (includeEventTypePost && _eventTypePostId != null)
        'EventTypePostId': _eventTypePostId,
    };
  }

  String get postTagId => _postTagId;

  /// Optional override of the post tag's container template.
  /// Empty means the tag default, then the tag-name shell.
  String? get containerTemplateId => _containerTemplateId;

  String get dayTemplateId => _dayTemplateId;
  List<int> get daysOfWeek => UnmodifiableListView(_daysOfWeek);
  int get horizonWeeks => _horizonWeeks;
  bool get enabled => _enabled;
  String? get eventTypePostId => _eventTypePostId;

  bool get hasEventTypePost =>
      _eventTypePostId != null && _eventTypePostId!.isNotEmpty;

  void setPostTagId(final String postTagId) => _postTagId = postTagId.trim();
  void setContainerTemplateId(final String? containerTemplateId) =>
      _containerTemplateId = _blankToNull(containerTemplateId);
  void setDayTemplateId(final String dayTemplateId) =>
      _dayTemplateId = dayTemplateId.trim();
  void setDaysOfWeek(final Iterable<int> daysOfWeek) =>
      _daysOfWeek = _normalizeDays(daysOfWeek);
  void setHorizonWeeks(final int horizonWeeks) =>
      _horizonWeeks = clampHorizonWeeks(horizonWeeks);
  void setEnabled(final bool enabled) => _enabled = enabled;
  void setEventTypePostId(final String? eventTypePostId) =>
      _eventTypePostId = _blankToNull(eventTypePostId);

  SeasonProgrammeLine copy({bool includeEventTypePost = true}) {
    return SeasonProgrammeLine(
      postTagId: _postTagId,
      containerTemplateId: _containerTemplateId,
      dayTemplateId: _dayTemplateId,
      daysOfWeek: _daysOfWeek,
      horizonWeeks: _horizonWeeks,
      enabled: _enabled,
      eventTypePostId: includeEventTypePost ? _eventTypePostId : null,
    );
  }
}

/// Per-location checklist copied by the season wizard.
///
/// Document id is the catalogue location id (`user_locations/{id}`).
/// Editing a package does not change seasons already created.
class SeasonProgrammePackage {
  SeasonProgrammePackage({
    required String id,
    required String location,
    String? locationRootPostId,
    List<SeasonProgrammeLine> lines = const [],
  }) {
    _id = id.trim();
    _location = location.trim();
    _locationRootPostId = _blankToNull(locationRootPostId);
    _lines = _uniqueLines(lines);
  }

  SeasonProgrammePackage.fromMap(
      final String id, final Map<String, dynamic> data) {
    _id = id.trim();
    _location = (data['Location'] as String? ?? '').trim();
    _locationRootPostId = _blankToNull(data['LocationRootPostId'] as String?);
    _lines = _uniqueLines(_parseLines(data['Lines']));
  }

  late String _id;
  late String _location;
  String? _locationRootPostId;
  late List<SeasonProgrammeLine> _lines;

  static String? _blankToNull(final String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return trimmed;
  }

  static List<SeasonProgrammeLine> _parseLines(final dynamic raw) {
    if (raw is! List) return const [];
    final lines = <SeasonProgrammeLine>[];
    for (final entry in raw) {
      if (entry is! Map) continue;
      lines.add(SeasonProgrammeLine.fromMap(Map<String, dynamic>.from(entry)));
    }
    return lines;
  }

  static List<SeasonProgrammeLine> _uniqueLines(
      final Iterable<SeasonProgrammeLine> lines) {
    final seen = <String>{};
    final unique = <SeasonProgrammeLine>[];
    for (final line in lines) {
      if (line.postTagId.isEmpty || !seen.add(line.postTagId)) continue;
      unique.add(line);
    }
    return unique;
  }

  Map<String, Object?> toJson() {
    return {
      'Location': _location,
      if (_locationRootPostId != null)
        'LocationRootPostId': _locationRootPostId,
      'Lines': [
        for (final line in _lines) line.toJson(includeEventTypePost: false),
      ],
    };
  }

  String get id => _id;
  String get location => _location;
  String? get locationRootPostId => _locationRootPostId;
  List<SeasonProgrammeLine> get lines => UnmodifiableListView(_lines);

  void setLocation(final String location) => _location = location.trim();
  void setLocationRootPostId(final String? locationRootPostId) =>
      _locationRootPostId = _blankToNull(locationRootPostId);
  void setLines(final List<SeasonProgrammeLine> lines) =>
      _lines = _uniqueLines(lines);
}

/// One season under a Year post. The cron reads enabled lines on seasons
/// whose [endDate] is still today or later.
class SeasonProgramme {
  SeasonProgramme({
    required String id,
    required String location,
    required String locationId,
    String? locationRootPostId,
    String title = '',
    String yearPostId = '',
    String? seasonPostId,
    DateTime? startDate,
    DateTime? endDate,
    String maintainerUserId = '',
    List<SeasonProgrammeLine> lines = const [],
    DateTime? lastFillAt,
    String? lastError,
  }) {
    _id = id.trim();
    _location = location.trim();
    _locationId = locationId.trim();
    _locationRootPostId = _blankToNull(locationRootPostId);
    _title = title.trim();
    _yearPostId = yearPostId.trim();
    _seasonPostId = _blankToNull(seasonPostId);
    _startDate =
        startDate == null ? null : SeasonProgrammeDates.dateOnly(startDate);
    _endDate = endDate == null ? null : SeasonProgrammeDates.dateOnly(endDate);
    _maintainerUserId = maintainerUserId.trim();
    _lines = SeasonProgrammePackage._uniqueLines(lines);
    _lastFillAt = lastFillAt;
    _lastError = _blankToNull(lastError);
  }

  SeasonProgramme.fromMap(final String id, final Map<String, dynamic> data) {
    _id = id.trim();
    _location = (data['Location'] as String? ?? '').trim();
    _locationId = (data['LocationId'] as String? ?? '').trim();
    _locationRootPostId = _blankToNull(data['LocationRootPostId'] as String?);
    _title = (data['Title'] as String? ?? '').trim();
    _yearPostId = (data['YearPostId'] as String? ?? '').trim();
    _seasonPostId = _blankToNull(data['SeasonPostId'] as String?);
    _startDate = SeasonProgrammeDates.parse(data['StartDate']);
    _endDate = SeasonProgrammeDates.parse(data['EndDate']);
    _maintainerUserId = (data['MaintainerUserId'] as String? ?? '').trim();
    _lines = SeasonProgrammePackage._uniqueLines(
      SeasonProgrammePackage._parseLines(data['Lines']),
    );
    _lastFillAt = _parseTimestamp(data['LastFillAt']);
    _lastError = _blankToNull(data['LastError']?.toString());
  }

  late String _id;
  late String _location;
  late String _locationId;
  String? _locationRootPostId;
  late String _title;
  late String _yearPostId;
  String? _seasonPostId;
  DateTime? _startDate;
  DateTime? _endDate;
  late String _maintainerUserId;
  late List<SeasonProgrammeLine> _lines;
  DateTime? _lastFillAt;
  String? _lastError;

  static String? _blankToNull(final String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    return trimmed;
  }

  static DateTime? _parseTimestamp(final dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is num) {
      return DateTime.fromMillisecondsSinceEpoch(value.toInt());
    }
    return null;
  }

  /// Fields the admin page may write. Fill stamps stay with the function.
  Map<String, Object?> toConfigJson() {
    return {
      'Location': _location,
      'LocationId': _locationId,
      'Title': _title,
      if (_locationRootPostId != null)
        'LocationRootPostId': _locationRootPostId,
      'YearPostId': _yearPostId,
      if (_seasonPostId != null) 'SeasonPostId': _seasonPostId,
      if (_startDate != null)
        'StartDate': SeasonProgrammeDates.format(_startDate!),
      if (_endDate != null) 'EndDate': SeasonProgrammeDates.format(_endDate!),
      'MaintainerUserId': _maintainerUserId,
      'Lines': [for (final line in _lines) line.toJson()],
    };
  }

  Map<String, Object?> toJson() {
    return {
      ...toConfigJson(),
      if (_lastFillAt != null) 'LastFillAt': Timestamp.fromDate(_lastFillAt!),
      if (_lastError != null) 'LastError': _lastError,
    };
  }

  String get id => _id;
  String get location => _location;
  String get locationId => _locationId;
  String? get locationRootPostId => _locationRootPostId;
  String get title => _title;
  String get yearPostId => _yearPostId;
  String? get seasonPostId => _seasonPostId;
  DateTime? get startDate => _startDate;
  DateTime? get endDate => _endDate;
  String get maintainerUserId => _maintainerUserId;
  List<SeasonProgrammeLine> get lines => UnmodifiableListView(_lines);
  DateTime? get lastFillAt => _lastFillAt;
  String? get lastError => _lastError;

  bool get hasBounds =>
      _startDate != null &&
      _endDate != null &&
      !_endDate!.isBefore(_startDate!);

  /// True when the cron has a maintainer and at least one line it can fill.
  bool get canScheduleFill =>
      hasBounds &&
      _maintainerUserId.isNotEmpty &&
      _lines.any((line) =>
          line.enabled &&
          line.dayTemplateId.isNotEmpty &&
          line.daysOfWeek.isNotEmpty &&
          line.hasEventTypePost);

  /// Inclusive overlap for the same catalogue location.
  ///
  /// A season that ends on the day another starts overlaps. Different
  /// locations do not. Missing bounds do not overlap.
  bool overlaps(final SeasonProgramme other) {
    if (!hasBounds || !other.hasBounds) return false;
    if (_locationId.isEmpty || _locationId != other.locationId) return false;
    final start = _startDate!;
    final end = _endDate!;
    final otherStart = other.startDate!;
    final otherEnd = other.endDate!;
    return !start.isAfter(otherEnd) && !otherStart.isAfter(end);
  }

  void setLocation(final String location) => _location = location.trim();
  void setLocationId(final String locationId) =>
      _locationId = locationId.trim();
  void setLocationRootPostId(final String? locationRootPostId) =>
      _locationRootPostId = _blankToNull(locationRootPostId);
  void setTitle(final String title) => _title = title.trim();
  void setYearPostId(final String yearPostId) =>
      _yearPostId = yearPostId.trim();
  void setSeasonPostId(final String? seasonPostId) =>
      _seasonPostId = _blankToNull(seasonPostId);
  void setStartDate(final DateTime? startDate) => _startDate =
      startDate == null ? null : SeasonProgrammeDates.dateOnly(startDate);
  void setEndDate(final DateTime? endDate) => _endDate =
      endDate == null ? null : SeasonProgrammeDates.dateOnly(endDate);
  void setMaintainerUserId(final String maintainerUserId) =>
      _maintainerUserId = maintainerUserId.trim();
  void setLines(final List<SeasonProgrammeLine> lines) =>
      _lines = SeasonProgrammePackage._uniqueLines(lines);
}
