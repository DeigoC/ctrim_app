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

  final member = User(
    id: 'member-1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-member',
  );

  SurveyRequest survey({
    bool allowResubmit = false,
    DateTime? unlockedAt,
  }) {
    return SurveyRequest(
      id: 'survey-1',
      cellGroupId: 'cg-1',
      title: 'Cell night',
      allowResubmit: allowResubmit,
      unlockedAt: unlockedAt,
      questions: [
        SurveyQuestion(id: 'q1', prompt: 'What stayed with you?'),
      ],
      recipientIds: const ['member-1'],
      recipientAuthIds: const ['auth-member'],
    );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
  });

  tearDown(() {
    debugAnswerFetchSurveyById = null;
    debugAnswerFetchResponse = null;
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpAnswer(
    WidgetTester tester, {
    required SurveyRequest request,
    SurveyResponse? response,
    bool preview = false,
  }) async {
    debugAnswerFetchSurveyById =
        (id) async => id == request.id ? request : null;
    debugAnswerFetchResponse = ({
      required String surveyId,
      required String userId,
    }) async =>
        response;
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: member,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AnswerSurveyPage(surveyId: request.id, preview: preview),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Share PDF stays hidden on a draft', (tester) async {
    await pumpAnswer(tester, request: survey());
    expect(find.byTooltip('Share PDF'), findsNothing);
    expect(find.text('Submit'), findsOneWidget);
  });

  testWidgets('preview has no Share PDF', (tester) async {
    await pumpAnswer(
      tester,
      request: survey(),
      preview: true,
    );
    expect(find.byTooltip('Share PDF'), findsNothing);
  });

  testWidgets('Share PDF appears after the current submission is in',
      (tester) async {
    await pumpAnswer(
      tester,
      request: survey(),
      response: SurveyResponse(
        userId: member.id,
        answers: [SurveyAnswer(questionId: 'q1', text: 'A quiet song')],
        submittedAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      ),
    );
    expect(find.text('A quiet song'), findsOneWidget);
    expect(find.byTooltip('Share PDF'), findsOneWidget);
  });

  testWidgets('Share PDF hides while an unlock still needs a resubmit',
      (tester) async {
    await pumpAnswer(
      tester,
      request: survey(
        allowResubmit: true,
        unlockedAt: DateTime(2026, 12, 20),
      ),
      response: SurveyResponse(
        userId: member.id,
        answers: [SurveyAnswer(questionId: 'q1', text: 'A quiet song')],
        submittedAt: DateTime(2026, 12, 10),
        updatedAt: DateTime(2026, 12, 10),
      ),
    );
    expect(find.text('Submit'), findsOneWidget);
    expect(find.byTooltip('Share PDF'), findsNothing);
  });

  testWidgets('Share PDF hides while a resubmit form is half edited',
      (tester) async {
    await pumpAnswer(
      tester,
      request: survey(
        allowResubmit: true,
        unlockedAt: DateTime(2026, 12, 10),
      ),
      response: SurveyResponse(
        userId: member.id,
        answers: [SurveyAnswer(questionId: 'q1', text: 'A quiet song')],
        submittedAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      ),
    );
    expect(find.byTooltip('Share PDF'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'A later song');
    await tester.pump();
    expect(find.byTooltip('Share PDF'), findsNothing);
  });
}
