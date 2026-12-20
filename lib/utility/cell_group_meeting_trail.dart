import '../models/event/event_head.dart';

/// Newest dated bulletin posts linked to one cell group.
class CellGroupMeetingTrail {
  CellGroupMeetingTrail._();

  /// Meetings for [cellGroupId], newest [EventHead.eventDate] first, capped at
  /// [limit]. Undated posts and other groups are left out.
  static List<EventHead> pickRecent({
    required Iterable<EventHead> heads,
    required String cellGroupId,
    int limit = 4,
  }) {
    final id = cellGroupId.trim();
    if (id.isEmpty || limit <= 0) return const [];

    final matches = heads
        .where((head) =>
            head.eventDate != null && head.cellGroupIDs.contains(id))
        .toList()
      ..sort((a, b) => b.eventDate!.compareTo(a.eventDate!));

    if (matches.length <= limit) return matches;
    return matches.sublist(0, limit);
  }
}
