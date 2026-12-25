import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/personal/answer_survey_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/survey_session_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  final survey = SurveyRequest(
    id: 'survey-1',
    cellGroupId: 'cg-1',
    title: 'Cell night',
    questions: [
      SurveyQuestion(id: 'q1', prompt: 'What stayed with you?'),
      SurveyQuestion(
        id: 'q2',
        prompt: 'Anything else?',
        required: false,
      ),
    ],
    recipientIds: const ['member-1'],
    recipientAuthIds: const ['auth-member'],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
    debugAnswerFetchSurveyById = (id) async => id == survey.id ? survey : null;
    debugAnswerFetchResponse = ({
      required String surveyId,
      required String userId,
    }) async =>
        null;
  });

  tearDown(() {
    debugAnswerFetchSurveyById = null;
    debugAnswerFetchResponse = null;
    SurveySessionCache.resetForTesting();
  });

  testWidgets('submit stays off until every required question is filled',
      (tester) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: User(
        id: 'member-1',
        forname: 'Mel',
        surname: 'Member',
        authID: 'auth-member',
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AnswerSurveyPage(surveyId: survey.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Optional'), findsOneWidget);
    expect(
      find.text('Fill every required question before you submit.'),
      findsOneWidget,
    );
    final submit = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Submit'),
    );
    expect(submit.onPressed, isNull);

    await tester.enterText(find.byType(TextField).first, 'A quiet song');
    await tester.pump();

    final ready = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Submit'),
    );
    expect(ready.onPressed, isNotNull);
  });

  testWidgets('submit stays off until a required choice is picked',
      (tester) async {
    final choiceSurvey = SurveyRequest(
      id: 'survey-choice',
      cellGroupId: 'cg-1',
      title: 'Cell night',
      questions: [
        SurveyQuestion(
          id: 'q1',
          prompt: 'Which night?',
          type: SurveyQuestionType.singleChoice,
          options: [
            SurveyOption(id: 'a', label: 'Tuesday'),
            SurveyOption(id: 'b', label: 'Thursday'),
          ],
        ),
      ],
      recipientIds: const ['member-1'],
      recipientAuthIds: const ['auth-member'],
    );
    debugAnswerFetchSurveyById =
        (id) async => id == choiceSurvey.id ? choiceSurvey : null;

    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: User(
        id: 'member-1',
        forname: 'Mel',
        surname: 'Member',
        authID: 'auth-member',
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AnswerSurveyPage(surveyId: choiceSurvey.id),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final submit = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Submit'),
    );
    expect(submit.onPressed, isNull);

    await tester.tap(find.text('Tuesday'));
    await tester.pump();

    final ready = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Submit'),
    );
    expect(ready.onPressed, isNotNull);
  });
}
