import 'package:ctrim_app/models/cell_group.dart';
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
    shareWithMembers: true,
    questions: [
      SurveyQuestion(id: 'q1', prompt: 'What stayed with you?'),
    ],
    recipientIds: const ['member-1', 'member-2'],
    recipientAuthIds: const ['auth-member', 'auth-two'],
  );
  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );
  final viewer = User(
    id: 'member-1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-member',
  );
  final peer = User(
    id: 'member-2',
    forname: 'Wes',
    surname: 'Waiting',
    authID: 'auth-two',
  );
  final submittedAt = DateTime(2026, 12, 20);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
    debugAnswerFetchSurveyById = (id) async => id == survey.id ? survey : null;
    debugAnswerFetchCellGroup = (id) async => id == group.id ? group : null;
    debugAnswerFetchProgress = ({
      required String surveyId,
      required String userId,
    }) async {
      if (userId != peer.id) return null;
      return SurveyProgress(
        userId: userId,
        submittedAt: submittedAt,
        updatedAt: submittedAt,
      );
    };
  });

  tearDown(() {
    debugAnswerFetchSurveyById = null;
    debugAnswerFetchResponse = null;
    debugAnswerFetchProgress = null;
    debugAnswerFetchCellGroup = null;
    debugAnswerMarkSubmitted = null;
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpAnswer(
    WidgetTester tester, {
    required SurveyResponse? ownResponse,
  }) async {
    debugAnswerFetchResponse = ({
      required String surveyId,
      required String userId,
    }) async =>
        userId == viewer.id ? ownResponse : null;
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: viewer,
      allUsers: [viewer, peer],
      allCellGroups: [group],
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
  }

  testWidgets('peer answers stay hidden until this person submits',
      (tester) async {
    await pumpAnswer(tester, ownResponse: null);

    expect(find.text('Members can read submissions'), findsOneWidget);
    expect(
      find.text('Submit first to read other people\'s answers.'),
      findsOneWidget,
    );
    expect(find.text('Wes Waiting'), findsNothing);
    expect(find.text('Submitted answers'), findsNothing);
  });

  testWidgets('after submit, other submitted people are listed',
      (tester) async {
    await pumpAnswer(
      tester,
      ownResponse: SurveyResponse(
        userId: viewer.id,
        answers: [SurveyAnswer(questionId: 'q1', text: 'A quiet song')],
        submittedAt: submittedAt,
        updatedAt: submittedAt,
      ),
    );

    expect(find.text('Submitted answers'), findsOneWidget);
    expect(find.text('Wes Waiting'), findsOneWidget);
    expect(
      find.text('Submit first to read other people\'s answers.'),
      findsNothing,
    );
  });
}
