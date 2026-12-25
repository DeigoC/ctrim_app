import 'dart:async';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/personal/open_survey_page.dart';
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
    recipientIds: const ['member-1'],
    recipientAuthIds: const ['auth-member'],
    managerAuthIds: const ['auth-lead'],
  );
  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
    debugFetchSurveyById = (id) async => id == survey.id ? survey : null;
    debugFetchCellGroup = (id) async => id == group.id ? group : null;
    debugOpenSurveyAnswerPage = (opened) => Scaffold(
          body: Text('answer:${opened.id}'),
        );
    debugOpenSurveyReviewPage = ({
      required CellGroup group,
      required SurveyRequest survey,
      required bool canManage,
    }) =>
        Scaffold(
          body: Text('review:${survey.id}:$canManage'),
        );
  });

  tearDown(() {
    debugFetchSurveyById = null;
    debugFetchCellGroup = null;
    debugOpenSurveyAnswerPage = null;
    debugOpenSurveyReviewPage = null;
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpOpen(
    WidgetTester tester, {
    required User user,
    bool preferReview = false,
    SurveyRequest? openedSurvey,
  }) async {
    final current = openedSurvey ?? survey;
    if (openedSurvey != null) {
      debugFetchSurveyById = (id) async => id == current.id ? current : null;
    }
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: user,
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OpenSurveyPage(
            surveyId: current.id,
            preferReview: preferReview,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a recipient opens the answer page', (tester) async {
    await pumpOpen(
      tester,
      user: User(
        id: 'member-1',
        forname: 'Mel',
        surname: 'Member',
        authID: 'auth-member',
      ),
    );

    expect(find.text('answer:survey-1'), findsOneWidget);
    expect(find.textContaining('review:'), findsNothing);
  });

  testWidgets('a manager who is not a recipient opens review', (tester) async {
    await pumpOpen(
      tester,
      user: User(
        id: 'lead-1',
        forname: 'Lee',
        surname: 'Leader',
        authID: 'auth-lead',
      ),
    );

    expect(find.text('review:survey-1:true'), findsOneWidget);
    expect(find.textContaining('answer:'), findsNothing);
  });

  testWidgets('a missing survey is not available', (tester) async {
    debugFetchSurveyById = (_) async => null;
    await pumpOpen(
      tester,
      user: User(
        id: 'member-1',
        forname: 'Mel',
        surname: 'Member',
        authID: 'auth-member',
      ),
    );

    expect(find.text('This survey is not available.'), findsOneWidget);
    expect(find.textContaining('answer:'), findsNothing);
  });

  testWidgets(
    'a review tap opens review even when the manager is a recipient',
    (tester) async {
      final both = SurveyRequest(
        id: 'survey-1',
        cellGroupId: 'cg-1',
        title: 'Cell night',
        recipientIds: const ['lead-1'],
        recipientAuthIds: const ['auth-lead'],
        managerAuthIds: const ['auth-lead'],
      );
      await pumpOpen(
        tester,
        preferReview: true,
        openedSurvey: both,
        user: User(
          id: 'lead-1',
          forname: 'Lee',
          surname: 'Leader',
          authID: 'auth-lead',
        ),
      );

      expect(find.text('review:survey-1:true'), findsOneWidget);
      expect(find.textContaining('answer:'), findsNothing);
    },
  );

  testWidgets(
    'a review tap still opens the answer page for a recipient who cannot review',
    (tester) async {
      await pumpOpen(
        tester,
        preferReview: true,
        user: User(
          id: 'member-1',
          forname: 'Mel',
          surname: 'Member',
          authID: 'auth-member',
        ),
      );

      expect(find.text('answer:survey-1'), findsOneWidget);
      expect(find.textContaining('review:'), findsNothing);
    },
  );

  testWidgets('a cached survey opens before the refresh finishes',
      (tester) async {
    SurveySessionCache.bindViewer(authId: 'auth-member', userId: 'member-1');
    SurveySessionCache.putSurvey(survey);
    final hold = Completer<SurveyRequest?>();
    debugFetchSurveyById = (_) => hold.future;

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
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: OpenSurveyPage(surveyId: survey.id),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('answer:survey-1'), findsOneWidget);
    expect(find.text('Loading surveys…'), findsNothing);

    hold.complete(survey);
    await tester.pumpAndSettle();
    expect(find.text('answer:survey-1'), findsOneWidget);
  });
}
