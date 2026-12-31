import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/widgets/surveys/survey_question_fields.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('a longer survey answer shows the image insert button',
      (tester) async {
    final question = SurveyQuestion(
      id: 'q1',
      prompt: 'What stayed with you?',
      type: SurveyQuestionType.longText,
    );
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
          FlutterQuillLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SurveyQuestionForm(
            question: question,
            answer: SurveyAnswer(
              questionId: question.id,
              type: question.type,
            ),
            readOnly: false,
            onChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();

    expect(
      find.byTooltip('Insert image').evaluate().isNotEmpty ||
          find.byTooltip('Insert image from URL').evaluate().isNotEmpty,
      isTrue,
    );
  });
}
