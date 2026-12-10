import 'dart:collection';

import 'cell_group_roster_helpers.dart';
import '../firebase/db_managers/event_db_manager.dart';
import '../firebase/db_managers/id_tracker.dart';
import '../models/event/event_attendance.dart';
import '../models/event/event_body.dart';
import '../models/event/event_head.dart';
import '../models/event/lead_speaker.dart';
import '../models/event/event_log.dart';
import '../models/event/event_media.dart';
import '../models/event/event_metadata.dart';
import '../models/event/event_program.dart';
import '../models/user.dart';
import 'notifications/broadcast_audience.dart';
import 'parent_link.dart';
import 'schedule_role_sync_dirty.dart';
import 'user_activity_messages.dart';
import 'user_activity_recorder.dart';

class EventContext {
  late final EventHead _head;
  // Not final: views set an empty placeholder, then the deferred fetch replaces it.
  late EventLog _log;
  late final EventMetadata _metadata;
  late final EventProgram _program;
  late final EventMedia _media; // ? doesn't have to be late
  late final String _currentUID;
  final EventBody _body = EventBody();
  EventAttendance? _attendance;
  bool _attendanceDirty = false;

  bool _canSaveTheEditing = false,
      _notifyBroadcast = false,
      _notifyScheduledMembers = false;

  /// Parent id as loaded / last saved — used to sync [ChildrenIDs] on save.
  String? _baselineParentID;

  /// Result of the last [updatePost] parent-link sync (for AppContext cache).
  Map<String, EventMetadata> _lastParentLinkSync = const {};

  // id (datetime milliseconds) to uids
  late final Map<int, List<String>> _roleAdditions, _roleRemovals;
  late final Map<int, String> _deletedRoleTitle;
  late final List<String> _contributorAdditionUIDs, _contributorRemovalUIDs;

  // template subtitles list (for posts created from templates)
  List<String>? _templateSubtitles;

  /// Draft expected attendees for create / template edit (written to attendance on publish).
  final List<String> _expectedAttendeeUserIDs = <String>[];

  /// Draft attendees chosen while creating a past-dated post (written on publish).
  final List<AttendeeEntry> _draftAttendees = <AttendeeEntry>[];

  /// Expected attendees as loaded from the server — used to sync schedule removals on save.
  List<String> _baselineExpectedUserIds = <String>[];

  /// Schedule fields last known synced / loaded — skip CF when unchanged (Q2-B).
  String _scheduleSyncBaseline = '';
  bool _programLoaded = false;

  // for viewing and editing
  EventContext.viewing(
      {required final EventHead eventHead,
      required final String currentUID,
      final List<String>? data}) {
    _head = eventHead;
    _canSaveTheEditing = false;
    _currentUID = currentUID;
    if (data != null) {
      _setWholePostFromTxt(data);
      _initialiseInternalLists();
      _programLoaded = true;
      _captureScheduleSyncBaseline();
    }
  }

  EventContext.adding(
      {required final String currentUserID,
      final String? parentID,
      final String? id}) {
    _metadata = EventMetadata(authorUID: currentUserID, parentID: parentID);
    _baselineParentID = parentID;
    _program = EventProgram();
    _programLoaded = true;
    _media = EventMedia();
    _head = EventHead(id: id ?? 'x'); // temporary
    _currentUID = currentUserID;
    _initialiseInternalLists();
    _captureScheduleSyncBaseline();
  }

  // * Head Related
  EventHead get head => _head;
  bool get notifyBroadcast => _notifyBroadcast;
  bool get notifyScheduledMembers => _notifyScheduledMembers;
  void setNotifyBroadcast(final bool newState) => _notifyBroadcast = newState;
  void setNotifyScheduledMembers(final bool newState) =>
      _notifyScheduledMembers = newState;

  // * Body Related
  bool get isBodyUntouched =>
      _body.json.compareTo(r'[{"insert":"Hello, time to start writing!\n"}]') ==
      0;
  List<dynamic> get body => _body.decodedJson;
  String get encodedBody => _body.json;
  bool isSameJson(final List<dynamic> json) => _body.compareTo(json) == 0;

  void setBodyJson(final List<dynamic> json) => _body.encodeJson(json);
  void setFetchedBody(final String encodedBody) => _body.setJson(encodedBody);

  // * Program Related (and the Event Date)
  EventProgram get program => _program;

  void setFetchedProgram(final EventProgram program) {
    _program = program;
    _programLoaded = true;
    _captureScheduleSyncBaseline();
  }

  /// Fingerprint of fields `sync_user_roles_for_post` denormalizes.
  String get scheduleSyncFingerprint => ScheduleRoleSyncDirty.fingerprint(
        eventDate: _head.eventDate,
        finishTime: _program.finishTime,
        roles: _program.roles,
        expectedUserIds: _attendance?.expectedUserIds ?? _expectedAttendeeUserIDs,
      );

  /// True when a dated post's My Schedule denorm may need the callable.
  bool get needsScheduleRoleSync => ScheduleRoleSyncDirty.needsUpdateSync(
        eventDate: _head.eventDate,
        baselineFingerprint: _scheduleSyncBaseline,
        currentFingerprint: scheduleSyncFingerprint,
      );

  /// Create / bulk: sync when dated and someone would land on My Schedule.
  bool get needsInitialScheduleRoleSync =>
      ScheduleRoleSyncDirty.needsInitialSync(
        eventDate: _head.eventDate,
        roles: _program.roles,
        expectedUserIds: _attendance?.expectedUserIds ?? _expectedAttendeeUserIDs,
      );

  void _captureScheduleSyncBaseline() {
    if (!_programLoaded) return;
    _scheduleSyncBaseline = scheduleSyncFingerprint;
  }

  // * Supplemental - Metadata Related
  EventMetadata get metadata => _metadata;
  void setFetchedMetadata(final EventMetadata data) {
    _metadata = data;
    _baselineParentID = data.parentID;
    // Prefer metadata TagIDs; fall back to head if metadata predates the field.
    if (data.tagIDs.isNotEmpty) {
      _head.setTagIDs(data.tagIDs);
    } else if (_head.tagIDs.isNotEmpty) {
      _metadata.setTagIDs(_head.tagIDs);
    }
    // Prefer metadata CellGroupIDs; fall back to head denorm.
    if (data.cellGroupIDs.isNotEmpty) {
      _head.setCellGroupIDs(data.cellGroupIDs);
    } else if (_head.cellGroupIDs.isNotEmpty) {
      _metadata.setCellGroupIDs(_head.cellGroupIDs);
    }
    // Keep head denorm in sync with metadata period-parent flag.
    _head.setIsPeriodParent(data.isPeriodParent);
    _initialiseInternalLists();
  }

  /// Parent ids whose [ChildrenIDs] were rewritten on the last [updatePost].
  Map<String, EventMetadata> get lastParentLinkSync => _lastParentLinkSync;

  // * Supplemental - Media Related
  EventMedia get media => _media;
  void setFetchedMedia(final EventMedia media) => _media = media;

  // * Logs Related
  EventLog get log => _log;
  void setFetchedLogs(final EventLog log) => _log = log;

  // * Attendance Related (private supplemental; null until fetched / signed-in load)
  EventAttendance? get attendance => _attendance;
  bool get hasLoadedAttendance => _attendance != null;
  bool get isAttendanceDirty => _attendanceDirty;

  /// Applies a server attendance snapshot.
  ///
  /// When [forceReplace] is false and staff lists are dirty (unsaved local edits),
  /// only [interested] is taken from the server so self-serve interest toggles do
  /// not wipe pending attendee/expected changes.
  void setFetchedAttendance(final EventAttendance attendance,
      {bool forceReplace = false}) {
    if (!forceReplace && _attendanceDirty && _attendance != null) {
      _attendance = EventAttendance.fromMap({
        'interested': {
          for (final e in attendance.interested.entries)
            e.key: e.value.toJson(),
        },
        'attendees': _attendance!.attendees.map((e) => e.toJson()).toList(),
        'expectedUserIds': List<String>.from(_attendance!.expectedUserIds),
      });
    } else {
      _attendance = attendance;
      if (forceReplace) {
        _attendanceDirty = false;
      }
      _baselineExpectedUserIds =
          List<String>.from(_attendance!.expectedUserIds);
      if (_programLoaded) {
        _captureScheduleSyncBaseline();
      }
    }
    _head.setInterestedCount(_attendance!.interestedCount);
    _head.setAttendeeCount(_attendance!.attendeeCount);
  }

  /// Local staff edit to attendees / expected checklist; enables post Save.
  void applyStaffAttendanceEdit(final EventAttendance attendance) {
    _attendance = attendance;
    _head.setInterestedCount(attendance.interestedCount);
    _head.setAttendeeCount(attendance.attendeeCount);
    _attendanceDirty = true;
    _canSaveTheEditing = true;
  }

  // * General logic

  Future<String> addNewPost({
    required String title,
    required String subtitle,
    required String uid,
    required String location,
    DateTime? eventDate,
    bool recordActivity = true,
  }) async {
    final IDTrackerDBManager idTrackerDBManager = IDTrackerDBManager();
    final String newID = await idTrackerDBManager.getAndIncrementEventID();

    final EventSupplementalDBManager dbManager =
        EventSupplementalDBManager(newID);
    final EventHeadDBManager headDBManager = EventHeadDBManager();
    final DateTime now = DateTime.now();

    // head stuff
    final headToUpload = EventHead(id: newID);
    headToUpload.setTitle(title);
    headToUpload.setSubtitle(subtitle);
    headToUpload.setRecentDate(now);
    headToUpload.setEventDate(_head.eventDate);
    headToUpload.setLocation(location);
    headToUpload.setTagIDs(_head.tagIDs);
    headToUpload.setCellGroupIDs(_head.cellGroupIDs);
    headToUpload.setIsPeriodParent(_metadata.isPeriodParent);
    headToUpload.setAttendeeCount(
      buildAttendanceForNewPost(expectedUserIds: const [], now: now)
          .attendeeCount,
    );
    headToUpload.setLeadSpeakers(_head.leadSpeakers);
    for (final mediaEntry in _head.media) {
      headToUpload.addMediaItem(
          src: mediaEntry['src']!,
          type: mediaEntry['type']!,
          title: mediaEntry['title']!);
    }

    // metadata
    _metadata.setLastUID(uid);
    _head.setIsPeriodParent(_metadata.isPeriodParent);

    // log, create the new one for creation
    _log = EventLog({'uid': uid, 'log': 'Publication', 'ts': now});

    await headDBManager.saveNewHead(headToUpload);
    await dbManager.addBody(_body.json);
    await dbManager.addMedia(_media);
    await dbManager.addMetadata(_metadata);
    await dbManager.setLog(_log);
    await dbManager.addProgram(_program);
    final expectedIds = await resolveExpectedUserIdsForNewPost();
    await dbManager.setAttendance(
      buildAttendanceForNewPost(expectedUserIds: expectedIds, now: now),
    );
    if (recordActivity) {
      await UserActivityRecorder().record(
        actorUserId: uid,
        log: UserActivityMessages.createdBulletinPost,
        documentId: newID,
        title: title,
      );
    }
    return newID;
  }

  Future<void> updatePost({required String log, required String uid}) async {
    final EventSupplementalDBManager dbManager = EventSupplementalDBManager(id);
    final EventHeadDBManager headDBManager = EventHeadDBManager();
    final DateTime now = DateTime.now();

    _head.setRecentDate(now);
    metadata.setLastUID(uid);
    _head.setIsPeriodParent(_metadata.isPeriodParent);

    _lastParentLinkSync = const {};
    final String? oldParent = _baselineParentID;
    final String? newParent = _metadata.parentID;
    if (oldParent != newParent) {
      final createsCycle = await ParentLink.wouldCreateCycleAsync(
        postId: id,
        newParentId: newParent,
        childrenOf: (candidateId) async {
          if (candidateId == id)
            return List<String>.from(_metadata.childrenPostIDs);
          return EventSupplementalDBManager(candidateId).fetchChildrenIDs();
        },
      );
      if (createsCycle) {
        throw StateError(
            'Cannot set parent: would create a related-post cycle');
      }
      _lastParentLinkSync = await dbManager.syncChildrenLinkage(
        childId: id,
        oldParentId: oldParent,
        newParentId: newParent,
        now: now,
      );
      _baselineParentID = newParent;
    }

    await dbManager.addLogEntry(logMessage: log, uid: uid, ts: now);

    await headDBManager.updateHead(_head);
    await dbManager.updateBody(_body.decodedJson);
    await dbManager.updateMetadata(_metadata);
    await dbManager.updateProgram(_program);
    await dbManager.updateMedia(_media);

    if (_attendanceDirty && _attendance != null) {
      final saved = await dbManager.saveStaffManagedAttendance(
        attendees: List<AttendeeEntry>.from(_attendance!.attendees),
        expectedUserIds: List<String>.from(_attendance!.expectedUserIds),
      );
      _attendance = saved;
      _head.setInterestedCount(saved.interestedCount);
      _head.setAttendeeCount(saved.attendeeCount);
      _attendanceDirty = false;
    }
    await UserActivityRecorder().record(
      actorUserId: uid,
      log: UserActivityMessages.editedBulletinPost,
      documentId: id,
      title: _head.title,
      note: log,
    );
  }

  /// User IDs removed from program roles or expected attendees (for schedule sync).
  List<String> collectRoleRemovalUserIds() {
    final uids = <String>{};
    for (final removed in _roleRemovals.values) {
      uids.addAll(removed);
    }
    final currentExpected = _attendance?.expectedUserIds ?? const <String>[];
    for (final id in _baselineExpectedUserIds) {
      if (!currentExpected.contains(id)) {
        uids.add(id);
      }
    }
    return uids.toList();
  }

  String get id => _head.id;
  bool isUserAdminOfPost(final String currentUID) =>
      _metadata.authorUID.compareTo(currentUID) == 0 ||
      _metadata.contributorUIDs.contains(currentUID);

  void allowSavingOfTheEdit() => _canSaveTheEditing = true;

  // This one is to be used after update is complete
  void resetSavingOfTheEdit() {
    if (_contributorAdditionUIDs.isNotEmpty) {
      _contributorAdditionUIDs.clear();
    }
    if (_contributorRemovalUIDs.isNotEmpty) {
      _contributorRemovalUIDs.clear();
    }
    if (_roleAdditions.isNotEmpty) {
      _roleAdditions.clear();
    }
    if (_roleRemovals.isNotEmpty) {
      _roleRemovals.clear();
      _deletedRoleTitle.clear();
    }
    _notifyBroadcast = true;
    _notifyScheduledMembers = true;
    _attendanceDirty = false;
    if (_attendance != null) {
      _baselineExpectedUserIds =
          List<String>.from(_attendance!.expectedUserIds);
    }
    _captureScheduleSyncBaseline();
    _canSaveTheEditing = false;
  }

  bool get canSaveTheEditing => _canSaveTheEditing;

  bool isUserContributor(final String currentUID) =>
      _metadata.contributorUIDs.contains(currentUID);
  bool isUserAuthor(final String currentUID) =>
      _metadata.authorUID.compareTo(currentUID) == 0;

  /// Keeps head and metadata [TagIDs] in sync.
  void applyTagIDs(final List<String> tagIDs) {
    _head.setTagIDs(tagIDs);
    _metadata.setTagIDs(tagIDs);
  }

  /// Keeps head and metadata [CellGroupIDs] in sync.
  void applyCellGroupIDs(final List<String> cellGroupIDs) {
    _head.setCellGroupIDs(cellGroupIDs);
    _metadata.setCellGroupIDs(cellGroupIDs);
  }

  /// Draft expected attendees for new posts / templates (not the live attendance doc).
  List<String> get expectedAttendeeUserIDs =>
      UnmodifiableListView(_expectedAttendeeUserIDs);

  void applyExpectedAttendeeUserIDs(final List<String> userIds) {
    _expectedAttendeeUserIDs
      ..clear()
      ..addAll({
        for (final id in userIds)
          if (id.isNotEmpty) id
      });
  }

  /// Replaces expected user IDs on the live attendance doc (if loaded).
  ///
  /// Interest and checked attendees are preserved. Marks attendance dirty and
  /// enables Save. Also keeps the draft expected list in sync.
  void replaceExpectedUserIds(final List<String> userIds) {
    applyExpectedAttendeeUserIDs(userIds);
    if (_attendance == null) return;
    applyStaffAttendanceEdit(EventAttendance.fromMap({
      'interested': {
        for (final e in _attendance!.interested.entries)
          e.key: e.value.toJson(),
      },
      'attendees': _attendance!.attendees.map((e) => e.toJson()).toList(),
      'expectedUserIds': List<String>.from(_expectedAttendeeUserIDs),
    }));
  }

  /// People marked as attended on a new post before it is published.
  ///
  /// Included in the attendance doc only when the event date is before [now].
  List<AttendeeEntry> get draftAttendees =>
      UnmodifiableListView(_draftAttendees);

  void applyDraftAttendees(final List<AttendeeEntry> attendees) {
    final seen = <String>{};
    _draftAttendees.clear();
    for (final entry in attendees) {
      final userId = entry.userId;
      if (!entry.isUser || userId == null || userId.isEmpty) continue;
      if (!seen.add(userId)) continue;
      _draftAttendees.add(entry);
    }
  }

  /// Attendance written when a post is first published.
  ///
  /// Past-dated drafts keep [draftAttendees]. Upcoming and undated posts
  /// store expected people only.
  EventAttendance buildAttendanceForNewPost({
    required List<String> expectedUserIds,
    DateTime? now,
  }) {
    final attendance = EventAttendance(expectedUserIds: expectedUserIds);
    final eventDate = _head.eventDate;
    final clock = now ?? DateTime.now();
    if (eventDate == null || !eventDate.isBefore(clock)) return attendance;
    for (final entry in _draftAttendees) {
      attendance.addAttendee(entry);
    }
    return attendance;
  }

  /// Resolves expected IDs for a new post: draft list, else linked CG roster members.
  Future<List<String>> resolveExpectedUserIdsForNewPost() async {
    if (_expectedAttendeeUserIDs.isNotEmpty) {
      return List<String>.from(_expectedAttendeeUserIDs);
    }
    final ids = await CellGroupRosterHelpers.fetchActiveLinkedUserIds(
        _head.cellGroupIDs);
    return ids.toList();
  }

  /// Keeps head denorm and metadata [IsPeriodParent] in sync.
  void applyIsPeriodParent(final bool value) {
    _metadata.setIsPeriodParent(value);
    _head.setIsPeriodParent(value);
  }

  /// Sets or clears this post's parent in memory (persisted on [updatePost]).
  void applyParentID(final String? parentID) {
    _metadata.setParentID(parentID);
  }

  /// Sets FCM [Topics] to the location umbrella when [includeLocationUmbrella] is true.
  void syncNotificationTopics({required bool includeLocationUmbrella}) {
    final resolved = BroadcastAudience.resolveFromPost(
      location: _head.location,
      includeLocationUmbrella: includeLocationUmbrella,
    );
    _metadata.clearTopics();
    _metadata.addAllTopics(resolved);
  }

  void _initialiseInternalLists() {
    if (_metadata.authorUID == _currentUID ||
        _metadata.contributorUIDs.contains(_currentUID)) {
      _contributorAdditionUIDs = List<String>.empty(growable: true);
      _contributorRemovalUIDs = List<String>.empty(growable: true);
    } else {
      _contributorAdditionUIDs = List.empty();
      _contributorRemovalUIDs = List.empty();
    }

    if (_metadata.contributorUIDs.contains(_currentUID) ||
        _metadata.authorUID == _currentUID) {
      _roleAdditions = <int, List<String>>{};
      _roleRemovals = <int, List<String>>{};
      _deletedRoleTitle = <int, String>{};
    } else {
      _roleAdditions = Map.unmodifiable({});
      _roleRemovals = Map.unmodifiable({});
      _deletedRoleTitle = Map.unmodifiable({});
    }
  }

  // * This one is going to be big
  // we need to run through all supplemental parts of a post (body, meta, media etc.)
  // and save it as a txt file. This file should be able to work backwards and create the
  // post from it to save having to read from the DB
  // ! The following is assumed when all of the post is fetched (including logs)
  String transformPostToTxtFile(final String version) {
    // * Head - RecentDate
    String result = '${_head.recentDate.millisecondsSinceEpoch}-$version';

    // * Body - whole json as 1 line?
    result += '\n----BODY_START----';
    result += '\n${_body.json}';
    result += '\n----BODY_END----';

    // * Program - Details
    result += '\n----PROGRAM_DETAILS_START----';
    result += '\n${_program.allDay ? '1' : '0'}';
    result +=
        '\n${_program.finishTime != null ? _program.finishTime!.millisecondsSinceEpoch.toString() : 'null'}';
    result += '\n${_program.online ? '1' : '0'}';
    result += '\n${_program.address}';
    result += '\n${_program.mapLink}';
    result += '\n----PROGRAM_DETAILS_END----';

    // * Program - Roles
    result += '\n----PROGRAM_ROLES_START----';
    final roles = _program.roles;
    for (final role in roles) {
      result += '\n${role['uids']}';
      result += '\n${role['title'] as String}';
      result += '\n${(role['detail'] as String).replaceAll('\n', r'\n')}';
      result +=
          '\n${role['start'] != null ? (role['start'] as DateTime).millisecondsSinceEpoch.toString() : 'null'}';
      result +=
          '\n${role['end'] != null ? (role['end'] as DateTime).millisecondsSinceEpoch.toString() : 'null'}';
      result += '\n${role['for_guests'] == true ? '1' : '0'}';
      result +=
          '\n${EventProgram.encodeRoleIdLine(role['id'] as int, EventProgram.tagIDsOf(role), standing: EventProgram.isStanding(role), requiresPeople: EventProgram.requiresPeople(role))}';
    }
    result += '\n----PROGRAM_ROLES_END----';

    // * Media
    result += '\n----MEDIA_START----';
    final items = media.allMedia;
    for (final item in items) {
      result += '\n${item['type']}';
      result += '\n${item['src']}';
      result += '\n${item['title']}';
      result += '\n${item['thumbnailSrc']}';
    }
    result += '\n----MEDIA_END----';

    // * Logs
    result += '\n----LOGS_START----';
    for (final entry in _log.logs) {
      final String log = (entry['log'] as String).replaceAll('\n', r'\n');
      final DateTime ts = entry['ts'];
      final String uid = entry['uid'];
      result += '\n$log';
      result += '\n${ts.millisecondsSinceEpoch}';
      result += '\n$uid';
    }
    result += '\n----LOGS_END----';

    // * Metadata
    result += '\n----META_START----';
    result += '\n${_metadata.authorUID}';
    result += '\n${_metadata.lastUID}';
    result += '\n${_metadata.contributorUIDs}';
    result += '\n${_metadata.parentID ?? 'null'}';
    result += '\n${_metadata.childrenPostIDs}';
    result += '\n${_metadata.topics}';
    result += '\n${_metadata.leadSpeakerUID ?? 'null'}';
    result += '\n${_metadata.isPeriodParent ? '1' : '0'}';
    result += '\n${_metadata.leadSpeakerUIDs}';
    result += '\n----META_END----';

    return result;
  }

  // refer to the transform method for parsing to a full post
  void _setWholePostFromTxt(List<String> lines) {
    // * Body - whole json as 1 line?
    final int bodyStartIndex =
        lines.indexWhere((element) => element.contains('----BODY_START----'));
    _body.setJson(lines[bodyStartIndex + 1]);

    // * Program - Details
    final int programDetailStartIndex = lines.indexWhere(
        (element) => element.contains('----PROGRAM_DETAILS_START----'));
    final int allDayIndex = programDetailStartIndex + 1;
    final int finishTimeIndex = programDetailStartIndex + 2;
    final int onlineIndex = programDetailStartIndex + 3;
    final int addressIndex = programDetailStartIndex + 4;
    final int mapLinkIndex = programDetailStartIndex + 5;

    _program = EventProgram();
    _program.setAllDay(lines[allDayIndex].compareTo('1') == 0);
    _program.setFinishTime(lines[finishTimeIndex].compareTo('null') == 0
        ? null
        : DateTime.fromMillisecondsSinceEpoch(
            int.parse(lines[finishTimeIndex])));
    _program.setOnline(lines[onlineIndex] == '1');
    _program.setAddress(lines[addressIndex]);
    _program.setMapLink(lines[mapLinkIndex]);

    // * Program - Roles
    final int programRoleStartIndex = lines.indexWhere(
        (element) => element.contains('----PROGRAM_ROLES_START----'));
    final int programRoleEndIndex = lines
        .indexWhere((element) => element.contains('----PROGRAM_ROLES_END----'));
    if (programRoleEndIndex != programRoleStartIndex + 1) {
      // sublist and create the roles from it
      _initialiseProgramRoles(
          lines.sublist(programRoleStartIndex + 1, programRoleEndIndex));
    }

    // * Media
    final int mediaStartIndex =
        lines.indexWhere((element) => element.contains('----MEDIA_START----'));
    final int mediaEndIndex =
        lines.indexWhere((element) => element.contains('----MEDIA_END----'));
    _media = EventMedia();
    if (mediaEndIndex != mediaStartIndex + 1) {
      // build roles from sublist
      _initialiseMedia(lines.sublist(mediaStartIndex + 1, mediaEndIndex));
    }

    // * Logs
    final int logsStartIndex =
        lines.indexWhere((element) => element.contains('----LOGS_START----'));
    final int logsEndIndex =
        lines.indexWhere((element) => element.contains('----LOGS_END----'));
    // Empty LOGS section is valid (new posts / deferred log fetch before cache).
    if (logsEndIndex != logsStartIndex + 1) {
      _initialiseLogs(lines.sublist(logsStartIndex + 1, logsEndIndex));
    } else {
      _log = EventLog.fromMap(const {'Logs': <dynamic>[]});
    }

    // * Metadata
    final int metadataStartIndex =
        lines.indexWhere((element) => element.contains('----META_START----'));
    _metadata = EventMetadata(
        authorUID: lines[metadataStartIndex + 1],
        parentID: lines[metadataStartIndex + 4] == 'null'
            ? null
            : lines[metadataStartIndex + 4]);

    _metadata.setLastUID(lines[metadataStartIndex + 2]);
    _metadata.contributorUIDs
        .addAll(_getListFromData(lines[metadataStartIndex + 3]));
    _metadata.childrenPostIDs
        .addAll(_getListFromData(lines[metadataStartIndex + 5]));

    String rawTopicsData = lines.elementAt(metadataStartIndex + 6);
    if (!rawTopicsData.contains('----META_END----')) {
      _metadata.addAllTopics(_getListFromData(rawTopicsData));
      final String rawLeadSpeaker = lines.elementAt(metadataStartIndex + 7);
      if (!rawLeadSpeaker.contains('----META_END----') &&
          rawLeadSpeaker != 'null') {
        _metadata.setLeadSpeakerUID(rawLeadSpeaker);
      }
      if (lines.length > metadataStartIndex + 8) {
        final String rawPeriod = lines.elementAt(metadataStartIndex + 8);
        if (!rawPeriod.contains('----META_END----')) {
          _metadata.setIsPeriodParent(rawPeriod == '1');
          _head.setIsPeriodParent(_metadata.isPeriodParent);
        }
      }
      if (lines.length > metadataStartIndex + 9) {
        final String rawSpeakers = lines.elementAt(metadataStartIndex + 9);
        if (!rawSpeakers.contains('----META_END----')) {
          final uids = _getListFromData(rawSpeakers);
          if (uids.isNotEmpty) {
            _metadata.setLeadSpeakerUIDs(uids);
          }
        }
      }
    }
    _baselineParentID = _metadata.parentID;
  }

  List<String> _getListFromData(final String rawData) {
    final String contributorLine =
        rawData.replaceAll('[', '').replaceAll(']', '').replaceAll(' ', '');
    final List<String> contributors = List.empty(growable: true);
    if (contributorLine.isNotEmpty && !contributorLine.contains(',')) {
      contributors.add(contributorLine);
    } else if (contributorLine.isNotEmpty) {
      contributors.addAll(contributorLine.split(','));
    }

    return contributors;
  }

  void _initialiseProgramRoles(final List<String> data) {
    // groups of 7 elements
    const int chunkSize = 7;
    final int numberOfChunks = data.length ~/ chunkSize;

    final List<List<String>> roles =
        List<List<String>>.generate(numberOfChunks, (index) {
      int startIndex = index * chunkSize;
      int endIndex = (index + 1) * chunkSize;
      return data.sublist(startIndex, endIndex);
    });

    for (final roleDataSet in roles) {
      final String uidLine = roleDataSet[0]
          .replaceAll('[', '')
          .replaceAll(']', '')
          .replaceAll(' ', '');
      final List<String> uids = List<String>.empty(growable: true);
      if (uidLine.isNotEmpty && !uidLine.contains(',')) {
        uids.add(uidLine);
      } else if (uidLine.isNotEmpty) {
        uids.addAll(uidLine.split(','));
      }

      final parsedId = EventProgram.parseRoleIdLine(roleDataSet[6]);
      _program.addRole(
          uids: uids,
          title: roleDataSet[1],
          detail: roleDataSet[2].replaceAll(r'\n', '\n'),
          start: roleDataSet[3].compareTo('null') != 0
              ? DateTime.fromMillisecondsSinceEpoch(int.parse(roleDataSet[3]))
              : null,
          end: roleDataSet[4].compareTo('null') != 0
              ? DateTime.fromMillisecondsSinceEpoch(int.parse(roleDataSet[4]))
              : null,
          forGuests: roleDataSet[5] == '1' ? true : false,
          id: parsedId.id,
          tagIDs: parsedId.tagIDs,
          standing: parsedId.standing,
          requiresPeople: parsedId.requiresPeople);
    }
  }

  void _initialiseMedia(final List<String> data) {
    // groups of 3
    const int chunkSize = 4;
    final int numberOfChunks = data.length ~/ chunkSize;

    final List<List<String>> media =
        List<List<String>>.generate(numberOfChunks, (index) {
      int startIndex = index * chunkSize;
      int endIndex = (index + 1) * chunkSize;
      return data.sublist(startIndex, endIndex);
    });

    for (final mediaItem in media) {
      if (mediaItem.length == 4) {
        _media.addMediaFile({
          'type': mediaItem[0],
          'src': mediaItem[1],
          'title': mediaItem[2],
          'thumbnailSrc': mediaItem[3]
        });
      } else {
        _media.addMediaFile(
            {'type': mediaItem[0], 'src': mediaItem[1], 'title': mediaItem[2]});
      }
    }
  }

  void _initialiseLogs(final List<String> data) {
    // groups of 3
    const int chunkSize = 3;
    final int numberOfChunks = data.length ~/ chunkSize;

    if (numberOfChunks == 0) {
      _log = EventLog.fromMap(const {'Logs': <dynamic>[]});
      return;
    }

    final List<List<String>> logs =
        List<List<String>>.generate(numberOfChunks, (index) {
      int startIndex = index * chunkSize;
      int endIndex = (index + 1) * chunkSize;
      return data.sublist(startIndex, endIndex);
    });

    final firstLog = logs.removeAt(0);

    _log = EventLog({
      'log': firstLog[0].replaceAll(r'\n', '\n'),
      'ts': DateTime.fromMillisecondsSinceEpoch(int.parse(firstLog[1])),
      'uid': firstLog[2]
    });

    for (final List<String> logItem in logs) {
      _log.addLog(
          log: logItem[0].replaceAll(r'\n', '\n'),
          uid: logItem[2],
          ts: DateTime.fromMillisecondsSinceEpoch(int.parse(logItem[1])));
    }
  }

  Map<int, List<String>> get roleAdditions =>
      UnmodifiableMapView(_roleAdditions);
  Map<int, List<String>> get roleRemovalals =>
      UnmodifiableMapView(_roleRemovals);
  String deletedRoleTitle(final int id) => _deletedRoleTitle[id]!;

  void addRoleAdditionNotification(final Iterable<String> uids, final int id) {
    if (_roleAdditions[id] == null) {
      _roleAdditions[id] = <String>[];
    }
    _roleAdditions[id]!.addAll(uids);
  }

  void addRoleRemovalNotification(final Iterable<String> uids, final int id) {
    if (_roleRemovals[id] == null) {
      _roleRemovals[id] = <String>[];
    }
    _roleRemovals[id]!.addAll(uids);
  }

  void addRoleDeletionTitle(final int id, final String title) =>
      _deletedRoleTitle[id] = title;

  /// Clears pending role add/remove tracking so a full schedule replace can
  /// record a fresh diff.
  void resetRoleDiffTracking() {
    if (_roleAdditions is UnmodifiableMapView) return;
    _roleAdditions.clear();
    _roleRemovals.clear();
    _deletedRoleTitle.clear();
  }

  void removeRoleAdditionNotification(final int id) =>
      _roleAdditions.remove(id);

  List<String> get contributorAdditionUIDs => _contributorAdditionUIDs;
  List<String> get contributorRemovalUIDs => _contributorRemovalUIDs;

  /// Replaces contributor UIDs and updates addition/removal tracking for save notifications.
  void applyContributorUIDs(List<String> newUIDs) {
    final previous = Set<String>.from(_metadata.contributorUIDs);
    final next = Set<String>.from(newUIDs);

    _metadata.contributorUIDs
      ..clear()
      ..addAll(newUIDs);

    for (final added in next.difference(previous)) {
      if (!_contributorAdditionUIDs.contains(added)) {
        _contributorAdditionUIDs.add(added);
      }
      _contributorRemovalUIDs.remove(added);
    }
    for (final removed in previous.difference(next)) {
      _contributorAdditionUIDs.remove(removed);
      if (!_contributorRemovalUIDs.contains(removed)) {
        _contributorRemovalUIDs.add(removed);
      }
    }
  }

  /// Sets or clears speakers on metadata and the head portrait fields.
  ///
  /// Order is kept. The first person is the cover photo.
  void applyLeadSpeakers(final List<LeadSpeakerSnapshot> speakers) {
    final normalized = LeadSpeakerSnapshot.normalize(speakers);
    _metadata
        .setLeadSpeakerUIDs(normalized.map((speaker) => speaker.uid).toList());
    _head.setLeadSpeakers(normalized);
  }

  /// Sets or clears a single speaker. Extra speakers are removed.
  void applyLeadSpeaker({
    required String? uid,
    String? imgSrc,
    String? name,
  }) {
    if (uid == null || uid.isEmpty) {
      applyLeadSpeakers(const []);
      return;
    }
    applyLeadSpeakers([
      LeadSpeakerSnapshot(uid: uid, imgSrc: imgSrc, name: name),
    ]);
  }

  /// Resolves [metadata.leadSpeakerUIDs] against [users] into head portraits.
  void syncLeadSpeakerHeadFromUsers(Iterable<User> users) {
    final byId = <String, User>{for (final user in users) user.id: user};
    final previous = <String, LeadSpeakerSnapshot>{
      for (final speaker in _head.leadSpeakers) speaker.uid: speaker,
    };
    final next = <LeadSpeakerSnapshot>[];
    for (final uid in _metadata.leadSpeakerUIDs) {
      final user = byId[uid];
      if (user != null) {
        next.add(LeadSpeakerSnapshot(
          uid: user.id,
          imgSrc: user.imgSrc,
          name: user.fullname,
        ));
      } else {
        next.add(previous[uid] ?? LeadSpeakerSnapshot(uid: uid));
      }
    }
    _head.setLeadSpeakers(next);
  }

  // template subtitles
  List<String>? get templateSubtitles => _templateSubtitles;
  void setTemplateSubtitles(final List<String>? subtitles) =>
      _templateSubtitles = subtitles;

  // template media pools
  List<Map<String, dynamic>>? _templateHeadMediaPool;
  List<Map<String, dynamic>>? _templateBodyMediaPool;

  List<Map<String, dynamic>>? get templateHeadMediaPool =>
      _templateHeadMediaPool;
  void setTemplateHeadMediaPool(final List<Map<String, dynamic>>? pool) =>
      _templateHeadMediaPool = pool;

  List<Map<String, dynamic>>? get templateBodyMediaPool =>
      _templateBodyMediaPool;
  void setTemplateBodyMediaPool(final List<Map<String, dynamic>>? pool) =>
      _templateBodyMediaPool = pool;
}
