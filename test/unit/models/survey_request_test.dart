import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/models/survey_request.dart';

void main() {
  group('SurveyRequest', () {
    test('trims fields, defaults sharing off, and drops blank ids', () {
      final survey = SurveyRequest(
        id: 's1',
        cellGroupId: ' cg ',
        title: '  Reflection  ',
        description: '  Bring a note  ',
        questions: [
          SurveyQuestion(id: ' q1 ', prompt: ' What stood out? '),
          SurveyQuestion(id: '', prompt: 'Skip'),
          SurveyQuestion(id: 'q1', prompt: 'Duplicate'),
        ],
        recipientIds: [' u1 ', '', 'u1', 'u2'],
        postIds: [' p1 ', ''],
        shareReplies: false,
      );

      expect(survey.origin, SurveyOrigin.cellGroup);
      expect(survey.cellGroupId, 'cg');
      expect(survey.title, 'Reflection');
      expect(survey.description, 'Bring a note');
      expect(survey.shareReplies, isFalse);
      expect(survey.shareWithMembers, isFalse);
      expect(survey.allowResubmit, isFalse);
      expect(survey.questions.map((q) => q.id), ['q1']);
      expect(survey.questions.single.required, isTrue);
      expect(survey.questions.single.prompt, 'What stood out?');
      expect(survey.recipientIds, ['u1', 'u2']);
      expect(survey.postIds, ['p1']);
      expect(survey.validate(), isNull);
      expect(() => survey.recipientIds.add('x'), throwsUnsupportedError);
    });

    test('validate requires a title and a non-empty question', () {
      final missingTitle = SurveyRequest(
        id: 's',
        cellGroupId: 'cg',
        title: '   ',
        questions: [SurveyQuestion(id: 'q1', prompt: 'Hello')],
      );
      final missingQuestion = SurveyRequest(
        id: 's',
        cellGroupId: 'cg',
        title: 'Week 3',
        questions: [SurveyQuestion(id: 'q1', prompt: '  ')],
      );

      expect(missingTitle.validate(), 'title');
      expect(missingQuestion.validate(), 'questions');
    });

    test('validate needs at least one required question', () {
      final survey = SurveyRequest(
        id: 's',
        cellGroupId: 'cg',
        title: 'Week 3',
        questions: [
          SurveyQuestion(id: 'q1', prompt: 'Hello', required: false),
        ],
      );
      expect(survey.validate(), 'required');
    });

    test('missing Required and AllowResubmit keep the old defaults', () {
      final survey = SurveyRequest.fromMap('abc', {
        'CellGroupId': 'cg',
        'Title': 'Untitled round',
        'Questions': [
          {'Id': 'q1', 'Prompt': 'Hi'},
        ],
      });
      expect(survey.allowResubmit, isFalse);
      expect(survey.shareWithMembers, isFalse);
      expect(survey.questions.single.required, isTrue);
    });

    test('an unlocked survey needs another submit after the unlock stamp', () {
      final unlockedAt = DateTime.utc(2026, 12, 10);
      final survey = SurveyRequest(
        id: 's',
        cellGroupId: 'cg',
        title: 'Week',
        allowResubmit: true,
        unlockedAt: unlockedAt,
        questions: [SurveyQuestion(id: 'q1', prompt: 'Hi')],
      );
      expect(
        survey.submissionIsCurrent(DateTime.utc(2026, 12, 9)),
        isFalse,
      );
      expect(
        survey.submissionIsCurrent(DateTime.utc(2026, 12, 11)),
        isTrue,
      );
      expect(survey.progressNeedsAnswer(null), isTrue);
    });

    test('fromMap reads Firestore fields and round-trips', () {
      final due = DateTime.utc(2026, 12, 20);
      final created = DateTime.utc(2026, 12, 1, 9);
      final survey = SurveyRequest.fromMap('abc', {
        'Origin': 'cellGroup',
        'CellGroupId': 'cg-1',
        'Title': 'After Sunday',
        'Description': '',
        'Questions': [
          {'Id': 'q1', 'Prompt': 'One'},
          {'Id': 'q2', 'Prompt': 'Two'},
        ],
        'RecipientIds': ['u1'],
        'RecipientAuthIds': ['auth-1'],
        'PostIds': ['post-1'],
        'DueDate': Timestamp.fromDate(due),
        'ShareReplies': true,
        'ShareWithMembers': true,
        'ManagerAuthIds': ['leader-auth'],
        'CreatedByUserId': 'leader',
        'CreatedAt': Timestamp.fromDate(created),
      });

      expect(survey.shareReplies, isTrue);
      expect(survey.shareWithMembers, isTrue);
      expect(survey.dueDate!.isAtSameMomentAs(due), isTrue);
      expect(survey.createdAt!.isAtSameMomentAs(created), isTrue);
      expect(survey.questions, hasLength(2));

      final again = SurveyRequest.fromMap('abc', survey.toJson());
      expect(again.title, 'After Sunday');
      expect(again.recipientAuthIds, ['auth-1']);
      expect(again.postIds, ['post-1']);
      expect(again.managerAuthIds, ['leader-auth']);
      expect(again.dueDate!.isAtSameMomentAs(due), isTrue);
      expect(again.toJson().containsKey('UpdatedAt'), isFalse);
    });

    test('missing share flag stays off and unknown origin stays cell group',
        () {
      final survey = SurveyRequest.fromMap('abc', {
        'CellGroupId': 'cg',
        'Title': 'Untitled round',
        'Questions': [
          {'Id': 'q1', 'Prompt': 'Hi'},
        ],
      });

      expect(survey.shareReplies, isFalse);
      expect(survey.shareWithMembers, isFalse);
      expect(survey.origin, SurveyOrigin.cellGroup);
      expect(survey.recipientIds, isEmpty);
    });

    test('dueDateHasPassed uses the calendar day', () {
      final due = DateTime(2026, 12, 15);
      expect(
        SurveyRequest.dueDateHasPassed(due, DateTime(2026, 12, 15, 23)),
        isFalse,
      );
      expect(
        SurveyRequest.dueDateHasPassed(due, DateTime(2026, 12, 16, 0, 1)),
        isTrue,
      );
      expect(SurveyRequest.dueDateHasPassed(null, DateTime(2026, 12, 20)),
          isFalse);
    });

    test('questionsMissingAnswers keeps survey order and ignores other text',
        () {
      final survey = SurveyRequest(
        id: 's',
        cellGroupId: 'cg',
        title: 'Week',
        questions: [
          SurveyQuestion(id: 'q1', prompt: 'First'),
          SurveyQuestion(id: 'q2', prompt: 'Second'),
          SurveyQuestion(id: 'q3', prompt: 'Third'),
        ],
      );

      final missing = survey.questionsMissingAnswers([
        SurveyAnswer(questionId: 'q1', text: '  yes '),
        SurveyAnswer(questionId: 'q2', text: '   '),
      ]);

      expect(missing.map((q) => q.id), ['q2', 'q3']);
      expect(
        survey.questionsMissingRequiredAnswers([
          SurveyAnswer(questionId: 'q1', text: 'yes'),
        ]).map((q) => q.id),
        ['q2', 'q3'],
      );
      final aligned = survey.answersAligned({'q3': 'later'});
      expect(aligned.map((a) => a.text), ['', '', 'later']);
    });

    test('questionsMissingRequiredAnswers skips optional blanks', () {
      final survey = SurveyRequest(
        id: 's',
        cellGroupId: 'cg',
        title: 'Week',
        questions: [
          SurveyQuestion(id: 'q1', prompt: 'Must answer'),
          SurveyQuestion(id: 'q2', prompt: 'Nice to have', required: false),
          SurveyQuestion(id: 'q3', prompt: 'Also required'),
        ],
      );

      expect(
        survey.questionsMissingRequiredAnswers([
          SurveyAnswer(questionId: 'q1', text: 'yes'),
        ]).map((q) => q.id),
        ['q3'],
      );
      expect(
        survey.questionsMissingOptionalAnswers([
          SurveyAnswer(questionId: 'q1', text: 'yes'),
        ]).map((q) => q.id),
        ['q2'],
      );
    });

    test('compareSurveyRequests puts the newest update first', () {
      final older = SurveyRequest(
        id: 'a',
        cellGroupId: 'cg',
        title: 'Zebra',
        updatedAt: DateTime.utc(2026, 1, 1),
      );
      final newer = SurveyRequest(
        id: 'b',
        cellGroupId: 'cg',
        title: 'Alpha',
        updatedAt: DateTime.utc(2026, 6, 1),
      );
      final undated = SurveyRequest(
        id: 'c',
        cellGroupId: 'cg',
        title: 'Middle',
      );

      final sorted = [older, undated, newer]..sort(compareSurveyRequests);
      expect(sorted.map((s) => s.id), ['b', 'a', 'c']);
    });
  });

  group('SurveyResponse', () {
    test('fromMap treats a timestamp as submitted', () {
      final at = DateTime.utc(2026, 12, 2, 18);
      final response = SurveyResponse.fromMap('u1', {
        'Answers': [
          {'QuestionId': 'q1', 'Text': 'Hello'},
        ],
        'SubmittedAt': Timestamp.fromDate(at),
      });

      expect(response.isSubmitted, isTrue);
      expect(response.submittedAt!.isAtSameMomentAs(at), isTrue);
      expect(response.textFor('q1'), 'Hello');
      expect(response.textFor('missing'), isEmpty);
      expect(
          () => response.answers.add(SurveyAnswer(questionId: 'q', text: 'x')),
          throwsUnsupportedError);
    });

    test('a draft has no submitted time', () {
      final response = SurveyResponse(
        userId: 'u1',
        answers: [SurveyAnswer(questionId: 'q1', text: 'draft')],
      );
      expect(response.isSubmitted, isFalse);
      expect(response.toJson().containsKey('SubmittedAt'), isFalse);
    });
  });

  group('SurveyProgress', () {
    test('an updated row without a stamp has started', () {
      final progress = SurveyProgress.fromMap('u1', {
        'UpdatedAt': Timestamp.fromDate(DateTime.utc(2026, 12, 3)),
      });
      expect(progress.hasStarted, isTrue);
      expect(progress.isSubmitted, isFalse);
    });
  });
}
