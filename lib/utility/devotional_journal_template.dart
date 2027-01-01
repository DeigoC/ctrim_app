import 'dart:convert';

import 'devotional_london_date.dart';

/// Five-heading Quill document for one journal day.
///
/// Starter lines live in [starters]. Edit those lists to add or reword a
/// prompt; the church-wide pick for a London date follows from the date and
/// the section code, not from a per-person or per-open draw.
class DevotionalJournalTemplate {
  DevotionalJournalTemplate._();

  static const List<String> headings = [
    'Message Of God',
    'Commands To Obey',
    'Sins to avoid',
    'Promises To Claim',
    'Personal Application',
  ];

  static const List<String> codes = ['MOG', 'CTO', 'STA', 'PTC', 'PA'];

  /// Sentence starters shown under each heading. One list per [codes] entry.
  static const List<List<String>> starters = [
    [
      'The message today is…',
      'What God is saying in this chapter is…',
      'The heart of today’s reading is…',
      'I hear God saying…',
      'The main point of this passage is…',
    ],
    [
      'The commands to obey today are…',
      'What the Word tells me to do is…',
      'God is calling me to…',
      'I am being asked to…',
      'The instruction I need to follow is…',
    ],
    [
      'The sins to avoid today are…',
      'What God is warning me about is…',
      'I need to turn away from…',
      'This passage warns me against…',
      'The attitude I should not keep is…',
    ],
    [
      'The promise I can claim today is…',
      'What I can hope for from this Word is…',
      'God is promising…',
      'I can hold on to…',
      'The assurance in this chapter is…',
    ],
    [
      'This relates to my life because…',
      'For me today, this means…',
      'In my current situation…',
      'I will apply this by…',
      'Where this meets me is…',
    ],
  ];

  /// Church-wide starter for [sectionIndex] on London [date] (`yyyy-MM-dd`).
  static String starterLine({
    required String date,
    required int sectionIndex,
  }) {
    final options = starters[sectionIndex];
    final hash = _stableHash('$date|${codes[sectionIndex]}');
    return options[hash % options.length];
  }

  static const List<String> _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  static const List<String> _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  /// Fixed English date so the stored journal does not follow the device locale.
  static String formattedDate(final String iso) {
    final parsed = DevotionalLondonDate.parseIso(iso);
    if (parsed == null) return iso;
    final local = DateTime(parsed.year, parsed.month, parsed.day);
    return '${_weekdays[local.weekday - 1]}, ${local.day} '
        '${_months[local.month - 1]} ${local.year}';
  }

  static List<Map<String, dynamic>> defaultDelta({
    required String date,
    String chapter = '',
  }) {
    final ops = <Map<String, dynamic>>[];
    final title = chapter.trim();
    if (title.isNotEmpty) {
      ops.add({'insert': title});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 1, 'align': 'center'},
      });
    }
    ops.add({'insert': formattedDate(date)});
    ops.add({
      'insert': '\n',
      'attributes': {'align': 'right'},
    });
    ops.add({'insert': '\n'});
    for (var i = 0; i < headings.length; i++) {
      ops.add({'insert': '${headings[i]} (${codes[i]})'});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 3},
      });
      ops.add({'insert': '${starterLine(date: date, sectionIndex: i)}\n'});
      ops.add({'insert': '\n'});
    }
    return ops;
  }

  static List<dynamic> defaultJson({
    required String date,
    String chapter = '',
  }) =>
      defaultDelta(date: date, chapter: chapter)
          .map((op) => Map<String, dynamic>.from(op))
          .toList();

  /// Heading-only document used before starter lines shipped.
  static List<Map<String, dynamic>> legacyDefaultDelta() {
    final ops = <Map<String, dynamic>>[];
    for (var i = 0; i < headings.length; i++) {
      ops.add({'insert': '${headings[i]} (${codes[i]})'});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 2},
      });
      ops.add({'insert': '\n'});
    }
    return ops;
  }

  static List<dynamic> legacyDefaultJson() =>
      legacyDefaultDelta().map((op) => Map<String, dynamic>.from(op)).toList();

  /// Starter template used before the chapter title, date, and image hint.
  static List<Map<String, dynamic>> previousStarterDelta({
    required String date,
  }) {
    final ops = <Map<String, dynamic>>[];
    for (var i = 0; i < headings.length; i++) {
      ops.add({'insert': '${headings[i]} (${codes[i]})'});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 2},
      });
      ops.add({'insert': '${starterLine(date: date, sectionIndex: i)}\n'});
      ops.add({'insert': '\n'});
    }
    return ops;
  }

  static List<dynamic> previousStarterJson({required String date}) =>
      previousStarterDelta(date: date)
          .map((op) => Map<String, dynamic>.from(op))
          .toList();

  /// Starting page used while the date was left-aligned normal text.
  static List<Map<String, dynamic>> previousLeftAlignedDateDelta({
    required String date,
    String chapter = '',
  }) {
    final ops = <Map<String, dynamic>>[];
    final title = chapter.trim();
    if (title.isNotEmpty) {
      ops.add({'insert': title});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 1, 'align': 'center'},
      });
    }
    ops.add({'insert': '${formattedDate(date)}\n'});
    ops.add({'insert': '\n'});
    for (var i = 0; i < headings.length; i++) {
      ops.add({'insert': '${headings[i]} (${codes[i]})'});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 3},
      });
      ops.add({'insert': '${starterLine(date: date, sectionIndex: i)}\n'});
      ops.add({'insert': '\n'});
    }
    return ops;
  }

  static List<dynamic> previousLeftAlignedDateJson({
    required String date,
    String chapter = '',
  }) =>
      previousLeftAlignedDateDelta(date: date, chapter: chapter)
          .map((op) => Map<String, dynamic>.from(op))
          .toList();

  /// Starting page used while the date was a right-aligned heading 2.
  static List<Map<String, dynamic>> previousRightAlignedDateDelta({
    required String date,
    String chapter = '',
  }) {
    final ops = <Map<String, dynamic>>[];
    final title = chapter.trim();
    if (title.isNotEmpty) {
      ops.add({'insert': title});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 1, 'align': 'center'},
      });
    }
    ops.add({'insert': formattedDate(date)});
    ops.add({
      'insert': '\n',
      'attributes': {'header': 2, 'align': 'right'},
    });
    ops.add({'insert': '\n'});
    for (var i = 0; i < headings.length; i++) {
      ops.add({'insert': '${headings[i]} (${codes[i]})'});
      ops.add({
        'insert': '\n',
        'attributes': {'header': 3},
      });
      ops.add({'insert': '${starterLine(date: date, sectionIndex: i)}\n'});
      ops.add({'insert': '\n'});
    }
    return ops;
  }

  static List<dynamic> previousRightAlignedDateJson({
    required String date,
    String chapter = '',
  }) =>
      previousRightAlignedDateDelta(date: date, chapter: chapter)
          .map((op) => Map<String, dynamic>.from(op))
          .toList();

  /// Body to open in the editor. An untouched heading-only, previous starter,
  /// previous right-aligned heading date, or previous left-aligned date draft
  /// is upgraded to that day's current template. Written notes stay as stored.
  static List<dynamic> openingBody({
    required String date,
    String chapter = '',
    List<dynamic>? stored,
  }) {
    if (stored == null || stored.isEmpty) {
      return defaultJson(date: date, chapter: chapter);
    }
    if (_isUntouchedTemplate(stored, date: date, chapter: chapter)) {
      return defaultJson(date: date, chapter: chapter);
    }
    return [
      for (final item in stored)
        if (item is Map) Map<String, dynamic>.from(item) else item,
    ];
  }

  static bool differsFromDefault(
    final List<dynamic>? body, {
    required String date,
    String chapter = '',
  }) {
    final normalized = normalize(body);
    if (normalized == normalize(defaultJson(date: date, chapter: chapter))) {
      return false;
    }
    if (_isUntouchedTemplate(body, date: date, chapter: chapter)) return false;
    return true;
  }

  static bool _isUntouchedTemplate(
    final List<dynamic>? body, {
    required String date,
    String chapter = '',
  }) {
    final normalized = normalize(body);
    if (normalized == normalize(legacyDefaultJson())) return true;
    if (normalized == normalize(previousStarterJson(date: date))) return true;
    if (normalized ==
        normalize(previousRightAlignedDateJson(date: date, chapter: chapter))) {
      return true;
    }
    if (normalized ==
        normalize(previousLeftAlignedDateJson(date: date, chapter: chapter))) {
      return true;
    }
    return false;
  }

  /// Canonical JSON of a Quill delta, ignoring a trailing empty document.
  ///
  /// Adjacent inserts with the same attributes are merged, matching the rewrite
  /// Quill applies when the journal template is loaded.
  static String normalize(final List<dynamic>? body) {
    final ops = <Map<String, dynamic>>[];
    if (body != null) {
      for (final raw in body) {
        if (raw is! Map) continue;
        final insert = raw['insert'];
        if (insert is String && insert.isEmpty) continue;
        final attrs = _canonicalAttrs(raw['attributes']);
        if (ops.isNotEmpty &&
            insert is String &&
            ops.last['insert'] is String &&
            _sameAttrs(ops.last['attributes'], attrs)) {
          ops.last['insert'] = '${ops.last['insert']}$insert';
          continue;
        }
        final op = <String, dynamic>{'insert': insert};
        if (attrs != null) op['attributes'] = attrs;
        ops.add(op);
      }
    }
    if (ops.isEmpty) {
      ops.add({'insert': '\n'});
    } else {
      final last = ops.last['insert'];
      if (last is String && !last.endsWith('\n')) {
        ops.add({'insert': '\n'});
      }
    }
    return jsonEncode(ops);
  }

  static Map<String, dynamic>? _canonicalAttrs(final dynamic raw) {
    if (raw is! Map || raw.isEmpty) return null;
    final keys = raw.keys.map((key) => '$key').toList()..sort();
    return {
      for (final key in keys) key: raw[key],
    };
  }

  static bool _sameAttrs(final dynamic left, final dynamic right) {
    if (left == null && right == null) return true;
    if (left is! Map || right is! Map) return false;
    if (left.length != right.length) return false;
    for (final key in left.keys) {
      if (left[key] != right[key]) return false;
    }
    return true;
  }

  /// FNV-1a so the same London date always picks the same starters.
  /// Dart [String.hashCode] is not stable across runs.
  static int _stableHash(final String input) {
    var hash = 2166136261;
    for (final unit in input.codeUnits) {
      hash ^= unit;
      hash = (hash * 16777619) & 0x7fffffff;
    }
    return hash;
  }
}
