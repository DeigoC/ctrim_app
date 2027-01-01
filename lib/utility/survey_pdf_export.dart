import '../models/survey_request.dart';
import 'quill_pdf_export.dart';

/// Maps a recipient's submitted answers onto the composed survey PDF.
abstract final class SurveyPdfExport {
  static String filename({
    required String title,
    required String surveyId,
  }) {
    return QuillPdfExport.surveyFilename(title: title, surveyId: surveyId);
  }

  /// Same print as [SurveyAnswerView]: choice labels, ranking lines, Quill
  /// long text, short text, or **No answer** when that view would say so.
  static List<QuillPdfSurveySection> sections({
    required SurveyRequest survey,
    required List<SurveyAnswer> answers,
  }) {
    final byId = {
      for (final answer in survey.answersAligned(answers))
        answer.questionId: answer,
    };
    return [
      for (final question in survey.questions)
        _sectionFor(
          question: question,
          answer: byId[question.id],
        ),
    ];
  }

  static QuillPdfSurveySection _sectionFor({
    required SurveyQuestion question,
    required SurveyAnswer? answer,
  }) {
    final adapted = SurveyRequest.adaptAnswer(
      question: question,
      stored: answer,
    );
    final filled = SurveyRequest.answerIsFilled(question, adapted);

    if (question.isLongText) {
      if (!filled) {
        return QuillPdfSurveySection(
          prompt: question.prompt,
          noAnswer: true,
        );
      }
      return QuillPdfSurveySection(
        prompt: question.prompt,
        quillBody: adapted.quill.toList(),
      );
    }

    if (question.isRanking || question.needsOptions) {
      if (!filled && !question.isRanking) {
        return QuillPdfSurveySection(
          prompt: question.prompt,
          noAnswer: true,
        );
      }
      final labels = [
        for (final id in adapted.optionIds) question.labelFor(id) ?? id,
      ];
      if (labels.isEmpty) {
        return QuillPdfSurveySection(
          prompt: question.prompt,
          noAnswer: true,
        );
      }
      if (question.isRanking) {
        return QuillPdfSurveySection(
          prompt: question.prompt,
          lines: [
            for (var i = 0; i < labels.length; i++) '${i + 1}. ${labels[i]}',
          ],
        );
      }
      return QuillPdfSurveySection(
        prompt: question.prompt,
        lines: [labels.join(', ')],
      );
    }

    final text = adapted.plainText.trim();
    if (text.isEmpty) {
      return QuillPdfSurveySection(
        prompt: question.prompt,
        noAnswer: true,
      );
    }
    return QuillPdfSurveySection(
      prompt: question.prompt,
      lines: [text],
    );
  }
}
