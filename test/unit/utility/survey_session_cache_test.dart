import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/utility/survey_session_cache.dart';
import 'package:ctrim_app/utility/survey_todo_cache.dart';
import 'package:flutter_test/flutter_test.dart';

SurveyRequest _survey(
  String id, {
  String title = 'Ask',
  String cellGroupId = 'cg',
  List<String> recipientIds = const ['u1', 'u2'],
  List<String> recipientAuthIds = const ['auth-1'],
  List<String> managerAuthIds = const ['auth-1'],
  bool shareReplies = false,
}) {
  return SurveyRequest(
    id: id,
    cellGroupId: cellGroupId,
    title: title,
    questions: [SurveyQuestion(id: 'q1', prompt: 'Why?')],
    recipientIds: recipientIds,
    recipientAuthIds: recipientAuthIds,
    managerAuthIds: managerAuthIds,
    shareReplies: shareReplies,
  );
}

void main() {
  tearDown(SurveySessionCache.resetForTesting);

  test('lists stay empty until the viewer is bound', () {
    SurveySessionCache.putAssigned('auth-1', [_survey('a')]);
    expect(SurveySessionCache.assigned('auth-1'), isNull);
  });

  test('a bound viewer can read the lists it stored', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    SurveySessionCache.putAssigned('auth-1', [_survey('a')]);
    SurveySessionCache.putProgress(
      surveyId: 'a',
      userId: 'u1',
      progress: SurveyProgress(userId: 'u1'),
    );

    expect(SurveySessionCache.assigned('auth-1')!.single.id, 'a');
    expect(
      SurveySessionCache.assignedProgressReady(
        userId: 'u1',
        surveys: SurveySessionCache.assigned('auth-1')!,
      ),
      isTrue,
    );
  });

  test('binding a different account clears the previous lists', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    SurveySessionCache.putAssigned('auth-1', [_survey('a')]);
    SurveySessionCache.bindViewer(authId: 'auth-2', userId: 'u2');

    expect(SurveySessionCache.assigned('auth-1'), isNull);
    expect(SurveySessionCache.surveyById('a'), isNull);
  });

  test('putSurvey replaces a cached row and leaves other lists alone', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    SurveySessionCache.putAssigned('auth-1', [_survey('a', title: 'Old')]);
    SurveySessionCache.putManaged('auth-1', [_survey('b')]);
    SurveySessionCache.putSurvey(_survey('a', title: 'New'));

    expect(SurveySessionCache.assigned('auth-1')!.single.title, 'New');
    expect(
      SurveySessionCache.managed('auth-1')!.map((survey) => survey.id).toSet(),
      {'a', 'b'},
    );
    expect(SurveySessionCache.surveyById('a')!.title, 'New');
  });

  test('putSurvey inserts a new survey onto the lists it belongs on', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    SurveySessionCache.putAssigned('auth-1', [_survey('a')]);
    SurveySessionCache.putManaged('auth-1', [_survey('a')]);
    SurveySessionCache.putAllCellGroup('auth-1', [_survey('a')]);
    SurveySessionCache.putShared('auth-1', const []);
    SurveySessionCache.putGroupManaged(
      authId: 'auth-1',
      groupId: 'cg',
      surveys: [_survey('a')],
    );
    SurveySessionCache.putSurvey(_survey('c', title: 'Created'));

    expect(
      SurveySessionCache.assigned('auth-1')!.map((survey) => survey.id),
      contains('c'),
    );
    expect(
      SurveySessionCache.managed('auth-1')!.map((survey) => survey.id),
      contains('c'),
    );
    expect(
      SurveySessionCache.allCellGroup('auth-1')!.map((survey) => survey.id),
      contains('c'),
    );
    expect(SurveySessionCache.shared('auth-1'), isEmpty);
    expect(
      SurveySessionCache.groupManaged(authId: 'auth-1', groupId: 'cg')!
          .map((survey) => survey.id),
      contains('c'),
    );
  });

  test('group lists stay with the bound viewer', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    SurveySessionCache.putGroupAll(
      authId: 'auth-1',
      groupId: 'cg',
      surveys: [_survey('a')],
    );
    SurveySessionCache.putGroupShared(
      authId: 'auth-1',
      groupId: 'cg',
      surveys: [_survey('s', shareReplies: true)],
    );

    expect(
      SurveySessionCache.groupAll(authId: 'auth-1', groupId: 'cg')!.single.id,
      'a',
    );
    expect(
      SurveySessionCache.groupShared(authId: 'auth-1', groupId: 'cg')!
          .single
          .id,
      's',
    );
    expect(
      SurveySessionCache.groupManaged(authId: 'auth-1', groupId: 'cg'),
      isNull,
    );
  });

  test('a guest bind clears the previous lists', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    SurveySessionCache.putAssigned('auth-1', [_survey('a')]);
    SurveySessionCache.bindViewer(authId: '', userId: '');

    expect(SurveySessionCache.assigned('auth-1'), isNull);
    expect(SurveySessionCache.surveyById('a'), isNull);
  });

  test('SurveyTodoCache.clear drops the session survey cache', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    SurveySessionCache.putAssigned('auth-1', [_survey('a')]);
    SurveyTodoCache.instance.clear();

    expect(SurveySessionCache.assigned('auth-1'), isNull);
    expect(SurveySessionCache.surveyById('a'), isNull);
  });

  test('removeSurvey drops the request, lists, and progress', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    final survey = _survey('a');
    SurveySessionCache.putAssigned('auth-1', [survey]);
    SurveySessionCache.putProgress(
      surveyId: 'a',
      userId: 'u1',
      progress: SurveyProgress(userId: 'u1'),
    );
    SurveySessionCache.removeSurvey('a');

    expect(SurveySessionCache.surveyById('a'), isNull);
    expect(SurveySessionCache.assigned('auth-1'), isEmpty);
    expect(
      SurveySessionCache.progressLoaded(surveyId: 'a', userId: 'u1'),
      isFalse,
    );
  });

  test('review progress is ready only after every recipient is stored', () {
    SurveySessionCache.bindViewer(authId: 'auth-1', userId: 'u1');
    final survey = _survey('a');
    SurveySessionCache.putSurvey(survey);
    SurveySessionCache.putProgress(
      surveyId: 'a',
      userId: 'u1',
      progress: null,
    );
    expect(
      SurveySessionCache.recipientsProgressReady(survey: survey),
      isFalse,
    );
    SurveySessionCache.putProgress(
      surveyId: 'a',
      userId: 'u2',
      progress: SurveyProgress(userId: 'u2'),
    );
    expect(
      SurveySessionCache.recipientsProgressReady(survey: survey),
      isTrue,
    );
  });
}
