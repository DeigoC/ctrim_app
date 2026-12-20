import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/cell_group.dart';
import '../../models/cell_group_roster.dart';
import '../../models/event/event_head.dart';
import '../../utility/cache/directory_catalog_store.dart';
import '../../utility/cell_group_activity_stats.dart';
import '../../utility/cell_group_meeting_trail.dart';
import 'id_tracker.dart';

class CellGroupDBManager {
  static final CollectionReference<Map<String, dynamic>> _ref =
      FirebaseFirestore.instance
          .collection('cell_groups')
          .withConverter<Map<String, dynamic>>(
            fromFirestore: (snap, _) => snap.data() ?? {},
            toFirestore: (data, _) => data,
          );

  Future<List<CellGroup>> fetchAllGroups() async {
    final snapshot = await _ref.get();
    final groups = snapshot.docs
        .map((doc) => CellGroup.fromMap(doc.id, doc.data()))
        .toList();
    groups.sort((a, b) {
      final statusOrder =
          _statusRank(a.status).compareTo(_statusRank(b.status));
      if (statusOrder != 0) return statusOrder;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    return groups;
  }

  Future<CellGroup?> fetchGroup(final String id) async {
    final snap = await _ref.doc(id).get();
    if (!snap.exists) return null;
    return CellGroup.fromMap(snap.id, snap.data() ?? {});
  }

  Future<CellGroup> createGroup({
    required String name,
    String summary = '',
    String location = 'Belfast',
    List<String> leaderUserIds = const [],
    List<String> leaderAuthIds = const [],
    List<Map<String, dynamic>> media = const [],
    String? keyGraphicSrc,
    String status = CellGroupStatus.active,
    int? meetingWeekday,
    String meetingTime = '',
    String? postcode,
    double? latitude,
    double? longitude,
    String? meetingParentPostId,
    String? meetingTemplateId,
    required String createdByUserID,
  }) async {
    final id = await IDTrackerDBManager().getAndIncrementCellGroupID();
    final now = DateTime.now();
    final group = CellGroup(
      id: id,
      name: name,
      summary: summary,
      location: location,
      leaderUserIds: leaderUserIds,
      leaderAuthIds: leaderAuthIds,
      media: media,
      keyGraphicSrc: keyGraphicSrc,
      memberCount: 0,
      status: status,
      meetingWeekday: meetingWeekday,
      meetingTime: meetingTime,
      postcode: postcode,
      latitude: latitude,
      longitude: longitude,
      meetingParentPostId: meetingParentPostId,
      meetingTemplateId: meetingTemplateId,
      createdByUserID: createdByUserID,
      createdAt: now,
      updatedAt: now,
    );
    await _ref.doc(id).set(group.toJson());
    await CellGroupSupplementalDBManager(id).setRoster(CellGroupRoster());
    await DirectoryCatalogStore().upsertCellGroup(group);
    return group;
  }

  Future<void> updateGroup(final CellGroup group) async {
    group.setUpdatedAt(DateTime.now());
    final data = group.toJson();
    if (!group.hasCoordinates) {
      data['Postcode'] = FieldValue.delete();
      data['Latitude'] = FieldValue.delete();
      data['Longitude'] = FieldValue.delete();
    }
    if (group.meetingParentPostId == null) {
      data['MeetingParentPostId'] = FieldValue.delete();
    }
    if (group.meetingTemplateId == null) {
      data['MeetingTemplateId'] = FieldValue.delete();
    }
    await _ref.doc(group.id).update(data);
    await DirectoryCatalogStore().upsertCellGroup(group);
  }

  /// Updates only [MemberCount] denorm (e.g. after roster save).
  Future<void> updateMemberCount({
    required String id,
    required int memberCount,
  }) async {
    final count = memberCount < 0 ? 0 : memberCount;
    await _ref.doc(id).update({
      'MemberCount': count,
      'UpdatedAt': Timestamp.fromDate(DateTime.now()),
    });
    await DirectoryCatalogStore().patchCellGroupMemberCount(
      id: id,
      memberCount: count,
    );
  }

  /// Recent bulletin heads linked to this CG (`CellGroupIDs` array-contains).
  ///
  /// Newest [EventHead.eventDate] first. Composite index: `CellGroupIDs` +
  /// `EventDate`. An unordered `arrayContains` + `limit` follows document id
  /// order, and post ids are sequential strings, so older meetings crowd out
  /// the latest ones.
  Future<List<EventHead>> fetchMeetingTrail({
    required String cellGroupId,
    int limit = 4,
  }) async {
    final snapshot = await FirebaseFirestore.instance
        .collection('events')
        .where('CellGroupIDs', arrayContains: cellGroupId)
        .orderBy('EventDate', descending: true)
        .limit(limit)
        .get();
    final heads = snapshot.docs
        .map((doc) => EventHead.fromMap(doc.id, doc.data()))
        .toList();
    return CellGroupMeetingTrail.pickRecent(
      heads: heads,
      cellGroupId: cellGroupId,
      limit: limit,
    );
  }

  /// CG-linked bulletin heads with [EventHead.eventDate] in the rolling past
  /// activity window ([CellGroupActivityWindows.pastDays], exclusive of today).
  Future<List<EventHead>> fetchPastLinkedMeetings({
    DateTime? now,
  }) async {
    final DateTime clock = now ?? DateTime.now();
    final DateTime start = CellGroupActivityStats.pastWindowStart(clock);
    final DateTime end = CellGroupActivityStats.upcomingWindowStart(clock);

    final snapshot = await FirebaseFirestore.instance
        .collection('events')
        .where('EventDate', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('EventDate', isLessThan: Timestamp.fromDate(end))
        .get();

    return snapshot.docs
        .map((doc) => EventHead.fromMap(doc.id, doc.data()))
        .where((head) => head.cellGroupIDs.isNotEmpty && head.eventDate != null)
        .toList();
  }

  /// CG-linked bulletin heads with [EventHead.eventDate] from local today
  /// through [lookaheadDays] (default 56 = 8 weeks), exclusive end.
  Future<List<EventHead>> fetchUpcomingLinkedMeetings({
    DateTime? now,
    int lookaheadDays = 56,
  }) async {
    final DateTime clock = now ?? DateTime.now();
    final DateTime start = CellGroupActivityStats.upcomingWindowStart(clock);
    final DateTime end =
        start.add(Duration(days: lookaheadDays < 1 ? 1 : lookaheadDays));

    final snapshot = await FirebaseFirestore.instance
        .collection('events')
        .where('EventDate', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('EventDate', isLessThan: Timestamp.fromDate(end))
        .get();

    return snapshot.docs
        .map((doc) => EventHead.fromMap(doc.id, doc.data()))
        .where((head) => head.cellGroupIDs.isNotEmpty && head.eventDate != null)
        .toList();
  }

  /// CG-linked bulletin heads with [EventHead.eventDate] in the rolling
  /// chart-past + upcoming activity windows (see [CellGroupActivityStats]).
  ///
  /// Single-field `EventDate` range query — no composite index. Client filters
  /// to posts that actually link a cell group.
  Future<List<EventHead>> fetchLinkedMeetingsInActivityWindow({
    DateTime? now,
  }) async {
    final DateTime clock = now ?? DateTime.now();
    final DateTime start = CellGroupActivityStats.queryRangeStart(clock);
    final DateTime end = CellGroupActivityStats.queryRangeEndExclusive(clock);

    final snapshot = await FirebaseFirestore.instance
        .collection('events')
        .where('EventDate', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('EventDate', isLessThan: Timestamp.fromDate(end))
        .get();

    return snapshot.docs
        .map((doc) => EventHead.fromMap(doc.id, doc.data()))
        .where((head) => head.cellGroupIDs.isNotEmpty)
        .toList();
  }

  /// Overview dashboard snapshot: catalogue counts + linked meeting activity.
  Future<CellGroupActivityStats> fetchActivityStats({
    List<CellGroup>? groups,
    DateTime? now,
  }) async {
    final DateTime clock = now ?? DateTime.now();
    final catalogue = groups ?? await fetchAllGroups();
    final meetings = await fetchLinkedMeetingsInActivityWindow(now: clock);
    return CellGroupActivityStats.compute(
      groups: catalogue,
      meetings: meetings,
      now: clock,
    );
  }

  static int _statusRank(final String status) {
    switch (status) {
      case CellGroupStatus.active:
        return 0;
      case CellGroupStatus.paused:
        return 1;
      case CellGroupStatus.archived:
        return 2;
      default:
        return 3;
    }
  }
}

class CellGroupSupplementalDBManager {
  late final CollectionReference<Map<String, dynamic>> _colRef;
  late final String _cellGroupId;

  CellGroupSupplementalDBManager(String id) {
    _cellGroupId = id;
    _colRef = FirebaseFirestore.instance
        .collection('cell_groups')
        .doc(id)
        .collection('supplemental')
        .withConverter<Map<String, dynamic>>(
          fromFirestore: (snap, _) => snap.data() ?? {},
          toFirestore: (data, _) => data,
        );
  }

  String get cellGroupId => _cellGroupId;

  Future<CellGroupRoster> fetchRoster() async {
    final snap = await _colRef.doc('roster').get();
    if (!snap.exists) return CellGroupRoster();
    return CellGroupRoster.fromMap(snap.data() ?? {});
  }

  Future<void> setRoster(final CellGroupRoster roster) async {
    await _colRef.doc('roster').set(roster.toJson());
  }
}
