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
  static String normalize(final List<dynamic>? body) {
    final ops = <Map<String, dynamic>>[];
    if (body != null) {
      for (final raw in body) {
        if (raw is! Map) continue;
        final op = <String, dynamic>{};
        raw.forEach((key, value) {
          op['$key'] = value;
        });
        final insert = op['insert'];
        if (insert is String && insert.isEmpty) continue;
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
}
