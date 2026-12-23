import 'package:flutter/foundation.dart';

import '../firebase/db_managers/survey_request_db_manager.dart';
import 'survey_todo.dart';

/// Session count of assigned surveys still to do.
///
/// Not part of [AppContext]. Fetch on Personal open, when the shell paints,
/// and after submit. Startup does not wait on this.
class SurveyTodoCache extends ChangeNotifier {
  SurveyTodoCache._();

  static final SurveyTodoCache instance = SurveyTodoCache._();

  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  int _count = 0;
  int _generation = 0;
  Future<void>? _inflight;
  bool _refreshAgain = false;
  String _authId = '';
  String _userId = '';

  int get count => _count;

  /// Widget tests seed a count and skip the Firestore refresh.
  @visibleForTesting
  static bool debugHoldCount = false;

  @visibleForTesting
  void debugSetCount(int count) {
    _generation += 1;
    _inflight = null;
    _refreshAgain = false;
    final next = count < 0 ? 0 : count;
    if (next == _count) return;
    _count = next;
    notifyListeners();
  }

  void clear() {
    _generation += 1;
    _inflight = null;
    _refreshAgain = false;
    if (_count == 0) return;
    _count = 0;
    notifyListeners();
  }

  Future<void> refresh({
    required String authId,
    required String userId,
  }) {
    final trimmedAuth = authId.trim();
    final trimmedUser = userId.trim();
    if (debugHoldCount) {
      return Future<void>.value();
    }
    if (trimmedAuth.isEmpty || trimmedUser.isEmpty) {
      clear();
      return Future<void>.value();
    }
    _authId = trimmedAuth;
    _userId = trimmedUser;
    if (_inflight != null) {
      _refreshAgain = true;
      return _inflight!;
    }
    return _startRefresh();
  }

  Future<void> _startRefresh() {
    final generation = _generation;
    return _inflight = _refresh(
      authId: _authId,
      userId: _userId,
      generation: generation,
    ).whenComplete(() {
      _inflight = null;
      if (!_refreshAgain || generation != _generation) return;
      _refreshAgain = false;
      _startRefresh();
    });
  }

  Future<void> _refresh({
    required String authId,
    required String userId,
    required int generation,
  }) async {
    try {
      final surveys = await _db.fetchAssignedToAuth(authId);
      final progress = await Future.wait(surveys.map((survey) {
        return _db.fetchProgress(surveyId: survey.id, userId: userId);
      }));
      if (generation != _generation) return;
      final next = surveyTodoCount(
        surveys: surveys,
        progressBySurveyId: {
          for (var i = 0; i < surveys.length; i++) surveys[i].id: progress[i],
        },
      );
      if (next == _count) return;
      _count = next;
      notifyListeners();
    } catch (error, stack) {
      debugPrint('Survey to-do count failed: $error\n$stack');
    }
  }
}
