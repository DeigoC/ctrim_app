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
    description: 'After Tuesday',
    questions: [
      SurveyQuestion(id: 'q1', prompt: 'What stayed with you?'),
    ],
    recipientIds: const ['member-1'],
    recipientAuthIds: const ['auth-member'],
    managerAuthIds: const ['auth-lead'],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
    debugAnswerFetchSurveyById = (id) async => id == survey.id ? survey : null;
    debugAnswerFetchResponse = ({
      required String surveyId,
      required String userId,
    }) async {
      fail('preview must not read a response');
    };
  });

  tearDown(() {
    debugAnswerFetchSurveyById = null;
    debugAnswerFetchResponse = null;
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpPreview(WidgetTester tester, {required User user}) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: user,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AnswerSurveyPage(surveyId: survey.id, preview: true),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('manager preview is the answer form without submit',
      (tester) async {
    await pumpPreview(
      tester,
      user: User(
        id: 'lead-1',
        forname: 'Lee',
        surname: 'Leader',
        authID: 'auth-lead',
      ),
    );

    expect(find.text('Preview'), findsWidgets);
    expect(
      find.text(
        'This is what people see when they answer. Preview does not save a draft or submit.',
      ),
      findsOneWidget,
    );
    expect(find.text('What stayed with you?'), findsOneWidget);
    expect(find.text('After Tuesday'), findsOneWidget);
    expect(find.text('Submit'), findsNothing);
    expect(find.text('Save draft'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.readOnly, isTrue);
  });

  testWidgets('preview shows choice options without submit', (tester) async {
    final choiceSurvey = SurveyRequest(
      id: survey.id,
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
      managerAuthIds: const ['auth-lead'],
    );
    debugAnswerFetchSurveyById =
        (id) async => id == survey.id ? choiceSurvey : null;

    await pumpPreview(
      tester,
      user: User(
        id: 'lead-1',
        forname: 'Lee',
        surname: 'Leader',
        authID: 'auth-lead',
      ),
    );

    expect(find.text('Which night?'), findsOneWidget);
    expect(find.text('Tuesday'), findsOneWidget);
    expect(find.text('Thursday'), findsOneWidget);
    expect(find.text('Submit'), findsNothing);
  });

  testWidgets('a guest cannot use preview as the answer form', (tester) async {
    await pumpPreview(
      tester,
      user: User(
        id: '0',
        forname: 'Guest',
        surname: '',
      ),
    );

    expect(find.text('This survey is not assigned to you.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });
}
