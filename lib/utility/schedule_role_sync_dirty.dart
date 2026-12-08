/// Whether a post save should call `sync_user_roles_for_post`.
///
/// Fingerprint covers the fields the CF denormalizes onto
/// `users/{uid}/supplemental/roles`: event window, finish time, role id /
/// title / standing / clocks / assignees, and expected attendees. Title,
/// media, body, and location edits leave it unchanged.
class ScheduleRoleSyncDirty {
  ScheduleRoleSyncDirty._();

  /// Stable snapshot of schedule fields that affect My Schedule denorm.
  static String fingerprint({
    required DateTime? eventDate,
    required DateTime? finishTime,
    required Iterable<Map<String, dynamic>> roles,
    required Iterable<String> expectedUserIds,
  }) {
    final buffer = StringBuffer()
      ..write(eventDate?.millisecondsSinceEpoch ?? 'null')
      ..write('|')
      ..write(finishTime?.millisecondsSinceEpoch ?? 'null')
      ..write('|');

    final roleParts = <String>[];
    for (final role in roles) {
      final start = role['start'];
      final end = role['end'];
      final uids = List<String>.from((role['uids'] as List?) ?? const [])
        ..sort();
      roleParts.add([
        role['id'],
        role['title'] ?? '',
        role['standing'] == true,
        start is DateTime ? start.millisecondsSinceEpoch : 'null',
        end is DateTime ? end.millisecondsSinceEpoch : 'null',
        uids.join(','),
      ].join(';'));
    }
    roleParts.sort();
    buffer.write(roleParts.join('/'));
    buffer.write('|');

    final expected = List<String>.from(expectedUserIds)..sort();
    buffer.write(expected.join(','));
    return buffer.toString();
  }

  /// Update path: sync when the post is dated and schedule-relevant fields moved.
  static bool needsUpdateSync({
    required DateTime? eventDate,
    required String baselineFingerprint,
    required String currentFingerprint,
  }) {
    if (eventDate == null) return false;
    return baselineFingerprint != currentFingerprint;
  }

  /// Create / bulk path: sync when dated and someone would land on My Schedule.
  static bool needsInitialSync({
    required DateTime? eventDate,
    required Iterable<Map<String, dynamic>> roles,
    required Iterable<String> expectedUserIds,
  }) {
    if (eventDate == null) return false;
    for (final id in expectedUserIds) {
      if (id.trim().isNotEmpty) return true;
    }
    for (final role in roles) {
      final uids = role['uids'];
      if (uids is! List) continue;
      for (final uid in uids) {
        if (uid.toString().trim().isNotEmpty) return true;
      }
    }
    return false;
  }
}
