import '../models/survey_request.dart';

/// Session RAM for survey requests, list queries, and progress.
///
/// Off [AppContext] and Hive. Answer text stays a live read. Bound to the
/// signed-in account so a later session cannot paint the previous lists.
abstract final class SurveySessionCache {
  static String _authId = '';
  static String _userId = '';

  static final Map<String, SurveyRequest> _byId = {};
  static List<SurveyRequest>? _assigned;
  static List<SurveyRequest>? _managed;
  static List<SurveyRequest>? _all;
  static List<SurveyRequest>? _shared;
  static final Map<String, List<SurveyRequest>> _groupAll = {};
  static final Map<String, List<SurveyRequest>> _groupManaged = {};
  static final Map<String, List<SurveyRequest>> _groupShared = {};
  static final Map<String, SurveyProgress?> _progress = {};
  static final Set<String> _progressLoaded = {};

  static String get authId => _authId;
  static String get userId => _userId;

  /// Clears the cache when the signed-in account changes.
  static void bindViewer({
    required String authId,
    required String userId,
  }) {
    final nextAuth = authId.trim();
    final nextUser = userId.trim();
    if (nextAuth.isEmpty || nextUser.isEmpty) {
      clear();
      return;
    }
    if (_authId == nextAuth && _userId == nextUser) return;
    clear();
    _authId = nextAuth;
    _userId = nextUser;
  }

  static void clear() {
    _authId = '';
    _userId = '';
    _byId.clear();
    _assigned = null;
    _managed = null;
    _all = null;
    _shared = null;
    _groupAll.clear();
    _groupManaged.clear();
    _groupShared.clear();
    _progress.clear();
    _progressLoaded.clear();
  }

  static void resetForTesting() => clear();

  static SurveyRequest? surveyById(String id) {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return null;
    return _byId[trimmed];
  }

  static void putSurvey(SurveyRequest survey) {
    if (_authId.isEmpty || survey.id.isEmpty) return;
    _byId[survey.id] = survey;
    _assigned = _upsertIn(_assigned, survey, belongs: _isAssigned(survey));
    _managed = _upsertIn(_managed, survey, belongs: _isManaged(survey));
    _all = _upsertIn(_all, survey, belongs: survey.isCellGroupOrigin);
    _shared = _upsertIn(_shared, survey, belongs: survey.shareReplies);
    _upsertGroup(_groupAll, survey, belongs: true);
    _upsertGroup(_groupManaged, survey, belongs: _isManaged(survey));
    _upsertGroup(_groupShared, survey, belongs: survey.shareReplies);
  }

  static void removeSurvey(String id) {
    final trimmed = id.trim();
    if (trimmed.isEmpty) return;
    _byId.remove(trimmed);
    _assigned = _removeFrom(_assigned, trimmed);
    _managed = _removeFrom(_managed, trimmed);
    _all = _removeFrom(_all, trimmed);
    _shared = _removeFrom(_shared, trimmed);
    _removeFromGroup(_groupAll, trimmed);
    _removeFromGroup(_groupManaged, trimmed);
    _removeFromGroup(_groupShared, trimmed);
    _progress.removeWhere((key, _) => key.startsWith('$trimmed|'));
    _progressLoaded.removeWhere((key) => key.startsWith('$trimmed|'));
  }

  static List<SurveyRequest>? assigned(String authId) =>
      _listIfViewer(authId, _assigned);

  static void putAssigned(String authId, List<SurveyRequest> surveys) {
    if (!_sameViewer(authId)) return;
    _assigned = _storeList(surveys);
  }

  static List<SurveyRequest>? managed(String authId) =>
      _listIfViewer(authId, _managed);

  static void putManaged(String authId, List<SurveyRequest> surveys) {
    if (!_sameViewer(authId)) return;
    _managed = _storeList(surveys);
  }

  static List<SurveyRequest>? allCellGroup(String authId) =>
      _listIfViewer(authId, _all);

  static void putAllCellGroup(String authId, List<SurveyRequest> surveys) {
    if (!_sameViewer(authId)) return;
    _all = _storeList(surveys);
  }

  static List<SurveyRequest>? shared(String authId) =>
      _listIfViewer(authId, _shared);

  static void putShared(String authId, List<SurveyRequest> surveys) {
    if (!_sameViewer(authId)) return;
    _shared = _storeList(surveys);
  }

  static List<SurveyRequest>? groupAll({
    required String authId,
    required String groupId,
  }) =>
      _groupListIfViewer(authId, _groupAll, groupId);

  static void putGroupAll({
    required String authId,
    required String groupId,
    required List<SurveyRequest> surveys,
  }) {
    if (!_sameViewer(authId) || groupId.trim().isEmpty) return;
    _groupAll[groupId.trim()] = _storeList(surveys);
  }

  static List<SurveyRequest>? groupManaged({
    required String authId,
    required String groupId,
  }) =>
      _groupListIfViewer(authId, _groupManaged, groupId);

  static void putGroupManaged({
    required String authId,
    required String groupId,
    required List<SurveyRequest> surveys,
  }) {
    if (!_sameViewer(authId) || groupId.trim().isEmpty) return;
    _groupManaged[groupId.trim()] = _storeList(surveys);
  }

  static List<SurveyRequest>? groupShared({
    required String authId,
    required String groupId,
  }) =>
      _groupListIfViewer(authId, _groupShared, groupId);

  static void putGroupShared({
    required String authId,
    required String groupId,
    required List<SurveyRequest> surveys,
  }) {
    if (!_sameViewer(authId) || groupId.trim().isEmpty) return;
    _groupShared[groupId.trim()] = _storeList(surveys);
  }

  static bool progressLoaded({
    required String surveyId,
    required String userId,
  }) {
    return _progressLoaded.contains(_progressKey(surveyId, userId));
  }

  static SurveyProgress? progressFor({
    required String surveyId,
    required String userId,
  }) {
    return _progress[_progressKey(surveyId, userId)];
  }

  static void putProgress({
    required String surveyId,
    required String userId,
    required SurveyProgress? progress,
  }) {
    if (_authId.isEmpty) return;
    final key = _progressKey(surveyId, userId);
    if (key.endsWith('|') || key.startsWith('|')) return;
    _progress[key] = progress;
    _progressLoaded.add(key);
  }

  static bool assignedProgressReady({
    required String userId,
    required List<SurveyRequest> surveys,
  }) {
    if (_userId != userId.trim()) return false;
    for (final survey in surveys) {
      if (!progressLoaded(surveyId: survey.id, userId: userId)) return false;
    }
    return true;
  }

  static bool recipientsProgressReady({
    required SurveyRequest survey,
  }) {
    for (final userId in survey.recipientIds) {
      if (!progressLoaded(surveyId: survey.id, userId: userId)) return false;
    }
    return true;
  }

  static bool _sameViewer(String authId) =>
      _authId.isNotEmpty && _authId == authId.trim();

  static List<SurveyRequest>? _listIfViewer(
    String authId,
    List<SurveyRequest>? list,
  ) {
    if (!_sameViewer(authId) || list == null) return null;
    return list;
  }

  static List<SurveyRequest>? _groupListIfViewer(
    String authId,
    Map<String, List<SurveyRequest>> lists,
    String groupId,
  ) {
    if (!_sameViewer(authId)) return null;
    return lists[groupId.trim()];
  }

  static List<SurveyRequest> _storeList(List<SurveyRequest> surveys) {
    final stored = List<SurveyRequest>.unmodifiable(surveys);
    for (final survey in stored) {
      if (survey.id.isEmpty) continue;
      _byId[survey.id] = survey;
    }
    return stored;
  }

  static bool _isAssigned(SurveyRequest survey) {
    return survey.recipientAuthIds.contains(_authId) ||
        survey.recipientIds.contains(_userId);
  }

  static bool _isManaged(SurveyRequest survey) {
    return survey.managerAuthIds.contains(_authId);
  }

  static List<SurveyRequest>? _upsertIn(
    List<SurveyRequest>? list,
    SurveyRequest survey, {
    required bool belongs,
  }) {
    if (list == null) return null;
    if (!belongs) return _removeFrom(list, survey.id);
    var found = false;
    final next = <SurveyRequest>[];
    for (final row in list) {
      if (row.id == survey.id) {
        next.add(survey);
        found = true;
      } else {
        next.add(row);
      }
    }
    if (!found) next.add(survey);
    next.sort(compareSurveyRequests);
    return List<SurveyRequest>.unmodifiable(next);
  }

  static List<SurveyRequest>? _removeFrom(
    List<SurveyRequest>? list,
    String id,
  ) {
    if (list == null) return null;
    return List<SurveyRequest>.unmodifiable([
      for (final row in list)
        if (row.id != id) row,
    ]);
  }

  static void _upsertGroup(
    Map<String, List<SurveyRequest>> lists,
    SurveyRequest survey, {
    required bool belongs,
  }) {
    final groupId = survey.cellGroupId;
    for (final cachedGroupId in lists.keys.toList()) {
      final current = lists[cachedGroupId];
      if (current == null) continue;
      if (cachedGroupId != groupId) {
        lists[cachedGroupId] = _removeFrom(current, survey.id)!;
        continue;
      }
      lists[cachedGroupId] = _upsertIn(current, survey, belongs: belongs)!;
    }
  }

  static void _removeFromGroup(
    Map<String, List<SurveyRequest>> lists,
    String id,
  ) {
    for (final groupId in lists.keys.toList()) {
      lists[groupId] = _removeFrom(lists[groupId], id)!;
    }
  }

  static String _progressKey(String surveyId, String userId) =>
      '${surveyId.trim()}|${userId.trim()}';
}
