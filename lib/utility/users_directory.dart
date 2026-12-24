import '../models/event/event_attendance.dart';
import '../models/event/event_head.dart';
import '../models/event/event_metadata.dart';
import '../models/event/event_program.dart';
import '../models/user.dart';

/// Firestore `whereIn` / document-id batch limit.
const int usersDirectoryBatchSize = 30;

/// Guest slim directory: omit placeholders and legacy empty-Auth rows.
///
/// Dual-read: [isPlaceholder] or an empty [authID] counts as a placeholder.
bool guestDirectoryIncludesUser({
  required String authID,
  required bool isPlaceholder,
}) {
  if (isPlaceholder) return false;
  return authID.trim().isNotEmpty;
}

bool guestDirectoryIncludes(User user) => guestDirectoryIncludesUser(
      authID: user.authID,
      isPlaceholder: user.isPlaceholder,
    );

/// Signed-in fetches need a complete Hive blob. Guests may paint a slim cache.
bool cacheSatisfiesDirectoryRequest({
  required bool fullDirectory,
  required bool cacheComplete,
}) {
  if (!fullDirectory) return true;
  return cacheComplete;
}

List<String> uniqueDirectoryUserIds(Iterable<String> ids) {
  final seen = <String>{};
  final unique = <String>[];
  for (final raw in ids) {
    final id = raw.trim();
    if (id.isEmpty || !seen.add(id)) continue;
    unique.add(id);
  }
  return unique;
}

List<String> missingDirectoryUserIds({
  required Iterable<String> ids,
  required User? Function(String id) userById,
}) {
  return [
    for (final id in uniqueDirectoryUserIds(ids))
      if (userById(id) == null) id,
  ];
}

List<List<String>> chunkUserIds(
  Iterable<String> ids, {
  int size = usersDirectoryBatchSize,
}) {
  final unique = uniqueDirectoryUserIds(ids);
  if (unique.isEmpty) return const [];
  final chunks = <List<String>>[];
  for (var i = 0; i < unique.length; i += size) {
    final end = i + size < unique.length ? i + size : unique.length;
    chunks.add(unique.sublist(i, end));
  }
  return chunks;
}

/// Keep [current] in the directory after a fetch that may omit or replace it.
List<User> directoryIncludingUser({
  required List<User> users,
  required User current,
}) {
  return [
    for (final user in users)
      if (user.id != current.id) user,
    current,
  ];
}

/// Keep on-demand fills when a slim directory paint would otherwise replace RAM.
List<User> mergeDirectoryKeepingExtras({
  required List<User> fetched,
  required Iterable<User> existing,
}) {
  final ids = <String>{for (final user in fetched) user.id};
  return [
    ...fetched,
    for (final user in existing)
      if (!ids.contains(user.id)) user,
  ];
}

/// Speakers, author, contributors, schedule assignees, and attendance people.
Set<String> directoryUserIdsForPost({
  required EventHead head,
  EventMetadata? metadata,
  EventProgram? program,
  EventAttendance? attendance,
}) {
  final ids = <String>{};
  for (final speaker in head.leadSpeakers) {
    final uid = speaker.uid.trim();
    if (uid.isNotEmpty) ids.add(uid);
  }
  if (metadata != null) {
    final author = metadata.authorUID.trim();
    if (author.isNotEmpty) ids.add(author);
    ids.addAll(uniqueDirectoryUserIds(metadata.contributorUIDs));
  }
  if (program != null) {
    for (final role in program.roles) {
      final raw = role['uids'];
      if (raw is! List) continue;
      ids.addAll(uniqueDirectoryUserIds(raw.map((uid) => uid.toString())));
    }
  }
  if (attendance != null) {
    ids.addAll(uniqueDirectoryUserIds(attendance.expectedUserIds));
    for (final entry in attendance.attendees) {
      final uid = entry.userId?.trim() ?? '';
      if (entry.isUser && uid.isNotEmpty) ids.add(uid);
    }
    for (final entry in attendance.interested.values) {
      final uid = entry.userId?.trim() ?? '';
      if (uid.isNotEmpty) ids.add(uid);
    }
  }
  return ids;
}
