import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/utility/survey_todo.dart';
import 'package:flutter_test/flutter_test.dart';

SurveyRequest _survey(String id) {
  return SurveyRequest(
    id: id,
    cellGroupId: 'cg',
    title: 'Ask',
    questions: [SurveyQuestion(id: 'q1', prompt: 'Why?')],
  );
}

void main() {
  group('surveyTodoCount', () {
    test('counts assigned surveys that are not submitted', () {
      final surveys = [_survey('a'), _survey('b'), _survey('c')];
      expect(
        surveyTodoCount(
          surveys: surveys,
          progressBySurveyId: {
            'a': SurveyProgress(userId: 'u1'),
            'b': SurveyProgress(
              userId: 'u1',
              submittedAt: DateTime(2026, 12, 1),
            ),
            'c': null,
          },
        ),
        2,
      );
    });

    test('a draft still counts', () {
      expect(
        surveyTodoCount(
          surveys: [_survey('draft')],
          progressBySurveyId: {
            'draft': SurveyProgress(
              userId: 'u1',
              updatedAt: DateTime(2026, 12, 2),
            ),
          },
        ),
        1,
      );
    });

    test('an unlocked survey still counts until they submit again', () {
      final unlockedAt = DateTime(2026, 12, 10);
      final survey = SurveyRequest(
        id: 'open',
        cellGroupId: 'cg',
        title: 'Ask',
        allowResubmit: true,
        unlockedAt: unlockedAt,
        questions: [SurveyQuestion(id: 'q1', prompt: 'Why?')],
      );
      expect(
        surveyTodoCount(
          surveys: [survey],
          progressBySurveyId: {
            'open': SurveyProgress(
              userId: 'u1',
              submittedAt: DateTime(2026, 12, 9),
            ),
          },
        ),
        1,
      );
      expect(
        surveyTodoCount(
          surveys: [survey],
          progressBySurveyId: {
            'open': SurveyProgress(
              userId: 'u1',
              submittedAt: DateTime(2026, 12, 11),
            ),
          },
        ),
        0,
      );
    });

    test('hides at zero when every assigned survey is submitted', () {
      expect(
        surveyTodoCount(
          surveys: [_survey('done')],
          progressBySurveyId: {
            'done': SurveyProgress(
              userId: 'u1',
              submittedAt: DateTime(2026, 12, 3),
            ),
          },
        ),
        0,
      );
    });
  });
}
