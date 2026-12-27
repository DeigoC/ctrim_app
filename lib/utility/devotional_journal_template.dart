import 'dart:convert';

/// Five-heading Quill document for one journal day.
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

  static List<Map<String, dynamic>> defaultDelta() {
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

  static List<dynamic> defaultJson() =>
      defaultDelta().map((op) => Map<String, dynamic>.from(op)).toList();

  static bool differsFromDefault(final List<dynamic>? body) {
    return normalize(body) != normalize(defaultJson());
  }

  /// Canonical JSON of a Quill delta, ignoring a trailing empty document.
  ///
  /// Adjacent inserts with the same attributes are merged, matching the rewrite
  /// Quill applies when the five-heading template is loaded.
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
}
