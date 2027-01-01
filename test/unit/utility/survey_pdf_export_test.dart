import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/utility/survey_pdf_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final survey = SurveyRequest(
    id: 'survey-1',
    cellGroupId: 'cg-1',
    title: 'Cell night',
    questions: [
      SurveyQuestion(
        id: 'choice',
        prompt: 'Which nights?',
        type: SurveyQuestionType.multiChoice,
        options: [
          SurveyOption(id: 'tue', label: 'Tuesday'),
          SurveyOption(id: 'thu', label: 'Thursday'),
        ],
      ),
      SurveyQuestion(
        id: 'rank',
        prompt: 'Rank the evenings',
        type: SurveyQuestionType.ranking,
        options: [
          SurveyOption(id: 'tue', label: 'Tuesday'),
          SurveyOption(id: 'thu', label: 'Thursday'),
        ],
      ),
      SurveyQuestion(
        id: 'optional',
        prompt: 'Anything else?',
        required: false,
      ),
      SurveyQuestion(
        id: 'long',
        prompt: 'What stayed with you?',
        type: SurveyQuestionType.longText,
      ),
    ],
    recipientIds: const ['member-1'],
  );

  test('choice labels join with a comma', () {
    final sections = SurveyPdfExport.sections(
      survey: survey,
      answers: [
        SurveyAnswer(
          questionId: 'choice',
          type: SurveyQuestionType.multiChoice,
          optionIds: const ['tue', 'thu'],
        ),
      ],
    );
    expect(sections[0].lines, ['Tuesday, Thursday']);
    expect(sections[0].noAnswer, isFalse);
  });

  test('ranking prints numbered labels', () {
    final sections = SurveyPdfExport.sections(
      survey: survey,
      answers: [
        SurveyAnswer(
          questionId: 'rank',
          type: SurveyQuestionType.ranking,
          optionIds: const ['thu', 'tue'],
        ),
      ],
    );
    expect(sections[1].lines, ['1. Thursday', '2. Tuesday']);
  });

  test('a blank optional question is No answer', () {
    final sections = SurveyPdfExport.sections(
      survey: survey,
      answers: const [],
    );
    expect(sections[2].noAnswer, isTrue);
    expect(sections[2].lines, isEmpty);
  });

  test('a long-text answer keeps the Quill body', () {
    final quill = [
      {'insert': 'A quiet song'},
      {
        'insert': '\n',
        'attributes': {'bold': true},
      },
    ];
    final sections = SurveyPdfExport.sections(
      survey: survey,
      answers: [
        SurveyAnswer(
          questionId: 'long',
          type: SurveyQuestionType.longText,
          quill: quill,
        ),
      ],
    );
    expect(sections[3].noAnswer, isFalse);
    expect(sections[3].quillBody, isNotNull);
    expect(
      SurveyRequest.quillPlainText(sections[3].quillBody!),
      'A quiet song',
    );
  });
}
