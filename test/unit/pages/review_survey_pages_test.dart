import 'dart:async';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/cell_groups/review_cell_group_survey_page.dart';
import 'package:ctrim_app/pages/cell_groups/review_survey_person_page.dart';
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
    ],
    recipientIds: const ['member-1', 'member-2', 'ph-1'],
    recipientAuthIds: const ['auth-member', 'auth-two'],
    managerAuthIds: const ['auth-lead'],
  );
  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );
  final leader = User(
    id: 'lead-1',
    forname: 'Lee',
    surname: 'Leader',
    authID: 'auth-lead',
  );
  final started = User(
    id: 'member-1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-member',
  );
  final waiting = User(
    id: 'member-2',
    forname: 'Wes',
    surname: 'Waiting',
    authID: 'auth-two',
  );
  final placeholder = User(
    id: 'ph-1',
    forname: 'Pat',
    surname: 'Placeholder',
    isPlaceholder: true,
  );
  final admin = User(
    id: 'admin-1',
    forname: 'Ann',
    surname: 'Admin',
    isAreaAdmin: true,
    isLeader: true,
    authID: 'auth-admin',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
    debugReviewFetchSurveyById = (id) async => id == survey.id ? survey : null;
    debugReviewFetchProgress = ({
      required String surveyId,
      required String userId,
    }) async {
      if (userId == started.id) {
        return SurveyProgress(
          userId: userId,
          submittedAt: DateTime(2026, 12, 20),
          updatedAt: DateTime(2026, 12, 20),
        );
      }
      return null;
    };
    debugPersonAnswersFetchSurveyById =
        (id) async => id == survey.id ? survey : null;
    debugPersonAnswersFetchProgress = ({
      required String surveyId,
      required String userId,
    }) async {
      if (userId == started.id) {
        return SurveyProgress(
          userId: userId,
          submittedAt: DateTime(2026, 12, 20),
          updatedAt: DateTime(2026, 12, 20),
        );
      }
      return null;
    };
    debugPersonAnswersFetchResponse = ({
      required String surveyId,
      required String userId,
    }) async {
      if (userId != started.id) return null;
      return SurveyResponse(
        userId: userId,
        answers: [
          SurveyAnswer(questionId: 'q1', text: 'The prayer time'),
        ],
        submittedAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      );
    };
  });

  tearDown(() {
    debugReviewFetchSurveyById = null;
    debugReviewFetchProgress = null;
    debugPersonAnswersFetchSurveyById = null;
    debugPersonAnswersFetchProgress = null;
    debugPersonAnswersFetchResponse = null;
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpReview(
    WidgetTester tester, {
    required User user,
    bool canManage = true,
  }) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: user,
      allUsers: [leader, started, waiting, placeholder, admin],
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReviewCellGroupSurveyPage(
            group: group,
            survey: survey,
            canManage: canManage,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpPerson(
    WidgetTester tester, {
    required User viewer,
    required String userId,
    User? person,
    SurveyRequest? openSurvey,
    bool peerView = false,
  }) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: viewer,
      allUsers: [leader, started, waiting, placeholder, admin],
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReviewSurveyPersonPage(
            group: group,
            survey: openSurvey ?? survey,
            userId: userId,
            user: person,
            peerView: peerView,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('review lists people and status without answer text',
      (tester) async {
    await pumpReview(tester, user: leader);

    expect(find.text('Mel Member'), findsOneWidget);
    expect(find.text('Wes Waiting'), findsOneWidget);
    expect(find.text('Pat Placeholder'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('Not started'), findsOneWidget);
    expect(find.text('Waiting for an account'), findsOneWidget);
    expect(find.text('The prayer time'), findsNothing);
    expect(find.text('What stayed with you?'), findsNothing);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Members can read submissions'), findsOneWidget);
  });

  testWidgets('tapping a started person opens that person\'s answers',
      (tester) async {
    await pumpReview(tester, user: leader);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mel Member'));
    await tester.pumpAndSettle();

    expect(find.text('What stayed with you?'), findsOneWidget);
    expect(find.text('The prayer time'), findsOneWidget);
  });

  testWidgets('not started and placeholder rows do not open answers',
      (tester) async {
    await pumpReview(tester, user: leader);

    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wes Waiting'));
    await tester.pumpAndSettle();
    expect(find.text('What stayed with you?'), findsNothing);

    await tester.tap(find.text('Pat Placeholder'));
    await tester.pumpAndSettle();
    expect(find.text('What stayed with you?'), findsNothing);
  });

  testWidgets(
      'an area admin who cannot read replies sees status and no answers',
      (tester) async {
    await pumpReview(tester, user: admin, canManage: true);

    expect(
      find.text(
        'Answers stay with the group\'s leaders. Turn on sharing to read them.',
      ),
      findsOneWidget,
    );
    expect(find.text('Preview'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -800));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mel Member'));
    await tester.pumpAndSettle();
    expect(find.text('The prayer time'), findsNothing);
  });

  testWidgets('person answers page shows the written reply', (tester) async {
    await pumpPerson(
      tester,
      viewer: leader,
      userId: started.id,
      person: started,
    );

    expect(find.text('Mel Member'), findsWidgets);
    expect(find.text('The prayer time'), findsOneWidget);
  });

  testWidgets('a submitted member can open another submitted person',
      (tester) async {
    final shared = SurveyRequest(
      id: survey.id,
      cellGroupId: survey.cellGroupId,
      title: survey.title,
      shareWithMembers: true,
      questions: survey.questions.toList(),
      recipientIds: survey.recipientIds.toList(),
      recipientAuthIds: survey.recipientAuthIds.toList(),
      managerAuthIds: survey.managerAuthIds.toList(),
    );
    debugPersonAnswersFetchSurveyById =
        (id) async => id == shared.id ? shared : null;
    debugPersonAnswersFetchProgress = ({
      required String surveyId,
      required String userId,
    }) async {
      if (userId == started.id || userId == waiting.id) {
        return SurveyProgress(
          userId: userId,
          submittedAt: DateTime(2026, 12, 20),
          updatedAt: DateTime(2026, 12, 20),
        );
      }
      return null;
    };

    await pumpPerson(
      tester,
      viewer: waiting,
      userId: started.id,
      person: started,
      openSurvey: shared,
      peerView: true,
    );

    expect(find.text('The prayer time'), findsOneWidget);
  });

  testWidgets('person answers page prints chosen labels', (tester) async {
    final choiceSurvey = SurveyRequest(
      id: survey.id,
      cellGroupId: survey.cellGroupId,
      title: survey.title,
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
      recipientIds: survey.recipientIds.toList(),
      recipientAuthIds: survey.recipientAuthIds.toList(),
      managerAuthIds: survey.managerAuthIds.toList(),
    );
    debugPersonAnswersFetchSurveyById =
        (id) async => id == choiceSurvey.id ? choiceSurvey : null;
    debugPersonAnswersFetchResponse = ({
      required String surveyId,
      required String userId,
    }) async {
      if (userId != started.id) return null;
      return SurveyResponse(
        userId: userId,
        answers: [
          SurveyAnswer(
            questionId: 'q1',
            type: SurveyQuestionType.singleChoice,
            optionIds: const ['b'],
          ),
        ],
        submittedAt: DateTime(2026, 12, 20),
        updatedAt: DateTime(2026, 12, 20),
      );
    };

    await pumpPerson(
      tester,
      viewer: leader,
      userId: started.id,
      person: started,
      openSurvey: choiceSurvey,
    );

    expect(find.text('Which night?'), findsOneWidget);
    expect(find.text('Thursday'), findsOneWidget);
  });

  testWidgets('a cached review paints before the refresh finishes',
      (tester) async {
    SurveySessionCache.bindViewer(authId: 'auth-lead', userId: 'lead-1');
    SurveySessionCache.putSurvey(survey);
    for (final userId in survey.recipientIds) {
      SurveySessionCache.putProgress(
        surveyId: survey.id,
        userId: userId,
        progress: userId == started.id
            ? SurveyProgress(
                userId: userId,
                submittedAt: DateTime(2026, 12, 20),
                updatedAt: DateTime(2026, 12, 20),
              )
            : null,
      );
    }
    final hold = Completer<SurveyRequest?>();
    debugReviewFetchSurveyById = (_) => hold.future;

    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: leader,
      allUsers: [leader, started, waiting, placeholder, admin],
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ReviewCellGroupSurveyPage(
            group: group,
            survey: survey,
            canManage: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Mel Member'), findsOneWidget);
    expect(find.text('Loading surveys…'), findsNothing);

    hold.complete(survey);
    await tester.pumpAndSettle();
    expect(find.text('Mel Member'), findsOneWidget);
  });
}
