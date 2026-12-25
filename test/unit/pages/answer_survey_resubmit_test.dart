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

  final unlockedAt = DateTime(2026, 12, 20);
  final survey = SurveyRequest(
    id: 'survey-1',
    cellGroupId: 'cg-1',
    title: 'Cell night',
    allowResubmit: true,
    unlockedAt: unlockedAt,
    questions: [
      SurveyQuestion(id: 'q1', prompt: 'What stayed with you?'),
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
        SurveyResponse(
          userId: userId,
          answers: [SurveyAnswer(questionId: 'q1', text: 'A quiet song')],
          submittedAt: DateTime(2026, 12, 10),
          updatedAt: DateTime(2026, 12, 10),
        );
  });

  tearDown(() {
    debugAnswerFetchSurveyById = null;
    debugAnswerFetchResponse = null;
    SurveySessionCache.resetForTesting();
  });

  testWidgets('an unlocked survey asks them to submit again', (tester) async {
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

    expect(
      find.text(
          'This survey was updated. Check your answers and submit again.'),
      findsOneWidget,
    );
    expect(find.text('A quiet song'), findsOneWidget);
    expect(find.text('Submit'), findsOneWidget);
    expect(find.text('Save draft'), findsOneWidget);
  });
}
