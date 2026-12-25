import 'dart:async';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/cell_groups/cell_group_surveys_page.dart';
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

  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );
  final survey = SurveyRequest(
    id: 'run-1',
    cellGroupId: 'cg-1',
    title: 'Group night',
    managerAuthIds: const ['auth-lead'],
  );
  final leader = User(
    id: 'lead-1',
    forname: 'Lee',
    surname: 'Leader',
    authID: 'auth-lead',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveySessionCache.resetForTesting();
    debugCellGroupFetchSurveys = () async => [survey];
  });

  tearDown(() {
    debugCellGroupFetchSurveys = null;
    SurveySessionCache.resetForTesting();
  });

  Future<void> pumpPage(WidgetTester tester) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: leader,
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CellGroupSurveysPage(
            group: group,
            canManage: true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a leader sees the group surveys', (tester) async {
    await pumpPage(tester);

    expect(find.text('Group night'), findsOneWidget);
    expect(find.text('New survey'), findsOneWidget);
  });

  testWidgets('a cached group list paints before the refresh finishes',
      (tester) async {
    SurveySessionCache.bindViewer(authId: 'auth-lead', userId: 'lead-1');
    SurveySessionCache.putGroupManaged(
      authId: 'auth-lead',
      groupId: 'cg-1',
      surveys: [survey],
    );
    final hold = Completer<List<SurveyRequest>>();
    debugCellGroupFetchSurveys = () => hold.future;

    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: leader,
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: CellGroupSurveysPage(
            group: group,
            canManage: true,
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Group night'), findsOneWidget);
    expect(find.text('Loading surveys…'), findsNothing);

    hold.complete([survey]);
    await tester.pumpAndSettle();
    expect(find.text('Group night'), findsOneWidget);
  });
}
