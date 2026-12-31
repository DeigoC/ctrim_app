import 'dart:async';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/personal/my_surveys_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/survey_session_cache.dart';
import 'package:ctrim_app/utility/survey_todo_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );
  final assigned = SurveyRequest(
    id: 'ask-1',
    cellGroupId: 'cg-1',
    title: 'Assigned night',
    recipientIds: const ['member-1'],
    recipientAuthIds: const ['auth-member'],
  );
  final managed = SurveyRequest(
    id: 'run-1',
    cellGroupId: 'cg-1',
    title: 'Run night',
    managerAuthIds: const ['auth-lead'],
  );
  final shared = SurveyRequest(
    id: 'share-1',
    cellGroupId: 'cg-2',
    title: 'Shared night',
    shareReplies: true,
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveyTodoCache.debugHoldCount = true;
    SurveySessionCache.resetForTesting();
    debugPersonalFetchAssigned = (_) async => [assigned];
    debugPersonalFetchManaged = (_) async => [managed];
    debugPersonalFetchAll = () async => [managed, shared];
    debugPersonalFetchShared = () async => [managed, shared];
    // Overlap with managed is dropped by splitPersonalSurveyLists.
    debugPersonalFetchProgress = ({
      required String surveyId,
      required String userId,
    }) async =>
        null;
  });

  tearDown(() {
    SurveyTodoCache.debugHoldCount = false;
    SurveyTodoCache.instance.clear();
    debugPersonalFetchAssigned = null;
    debugPersonalFetchManaged = null;
    debugPersonalFetchAll = null;
    debugPersonalFetchShared = null;
    debugPersonalFetchProgress = null;
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpPage(WidgetTester tester, {required User user}) async {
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
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MySurveysPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('a member sees assigned surveys and cannot create',
      (tester) async {
    await pumpPage(
      tester,
      user: User(
        id: 'member-1',
        forname: 'Mel',
        surname: 'Member',
        authID: 'auth-member',
      ),
    );

    expect(find.text('To answer'), findsOneWidget);
    expect(find.text('Assigned night'), findsOneWidget);
    expect(find.text('Surveys you run'), findsNothing);
    expect(find.text('New survey'), findsNothing);
  });

  testWidgets('a listed leader sees assigned and surveys they run',
      (tester) async {
    debugPersonalFetchAssigned = (_) async => [assigned];
    await pumpPage(
      tester,
      user: User(
        id: 'lead-1',
        forname: 'Lee',
        surname: 'Leader',
        authID: 'auth-lead',
      ),
    );

    expect(find.text('To answer'), findsOneWidget);
    expect(find.text('Assigned night'), findsOneWidget);
    expect(find.text('Surveys you run'), findsOneWidget);
    expect(find.text('Run night'), findsOneWidget);
    expect(find.text('New survey'), findsOneWidget);
  });

  testWidgets('a Leader sees shared surveys they do not run', (tester) async {
    debugPersonalFetchAssigned = (_) async => const [];
    debugPersonalFetchManaged = (_) async => const [];
    debugPersonalFetchShared = () async => [shared];
    await pumpPage(
      tester,
      user: User(
        id: 'other-1',
        forname: 'Ora',
        surname: 'Leader',
        isLeader: true,
        authID: 'auth-other',
      ),
    );

    expect(find.text('Shared with Leaders'), findsOneWidget);
    expect(find.text('Shared night'), findsOneWidget);
    expect(find.text('Run night'), findsNothing);
    expect(find.text('New survey'), findsNothing);
  });

  testWidgets('a cached inbox paints before the refresh finishes',
      (tester) async {
    SurveySessionCache.bindViewer(authId: 'auth-member', userId: 'member-1');
    SurveySessionCache.putAssigned('auth-member', [assigned]);
    SurveySessionCache.putProgress(
      surveyId: assigned.id,
      userId: 'member-1',
      progress: null,
    );
    final hold = Completer<List<SurveyRequest>>();
    debugPersonalFetchAssigned = (_) => hold.future;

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
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MySurveysPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Assigned night'), findsOneWidget);
    expect(find.text('Loading surveys…'), findsNothing);

    hold.complete([assigned]);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Assigned night'), findsOneWidget);
  });

  testWidgets('pull to refresh fetches the inbox again', (tester) async {
    var fetches = 0;
    debugPersonalFetchAssigned = (_) async {
      fetches += 1;
      return [assigned];
    };
    await pumpPage(
      tester,
      user: User(
        id: 'member-1',
        forname: 'Mel',
        surname: 'Member',
        authID: 'auth-member',
      ),
    );
    expect(fetches, 1);

    final refresh =
        tester.state<RefreshIndicatorState>(find.byType(RefreshIndicator));
    unawaited(refresh.show());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(fetches, 2);
    expect(find.text('Assigned night'), findsOneWidget);
  });
}
