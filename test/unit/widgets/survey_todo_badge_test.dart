import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/models/user_role_assignment.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/survey_todo_cache.dart';
import 'package:ctrim_app/widgets/personal/personal_nav_icon.dart';
import 'package:ctrim_app/widgets/personal/personal_surveys_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveyTodoCache.debugHoldCount = true;
    SurveyTodoCache.instance.debugSetCount(0);
  });

  tearDown(() {
    SurveyTodoCache.debugHoldCount = false;
    SurveyTodoCache.instance.clear();
  });

  Future<void> pumpHub(WidgetTester tester) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: User(
        id: 'pat',
        forname: 'Pat',
        surname: 'Lee',
        authID: 'auth-pat',
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: PersonalSurveysSection()),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> pumpTab(
    WidgetTester tester, {
    required User user,
    List<EventHead> heads = const [],
  }) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: user,
      heads: heads,
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PersonalNavIcon(icon: Icons.person),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('hub Surveys badge hides at zero', (tester) async {
    SurveyTodoCache.instance.debugSetCount(0);
    await pumpHub(tester);

    expect(find.text('Surveys'), findsWidgets);
    expect(find.byType(Badge), findsNothing);
  });

  testWidgets('hub Surveys badge shows the still-to-do count', (tester) async {
    await pumpHub(tester);
    SurveyTodoCache.instance.debugSetCount(2);
    await tester.pump();

    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('Personal tab badge adds schedule posts and survey to-do',
      (tester) async {
    final user = User(
      id: 'pat',
      forname: 'Pat',
      surname: 'Lee',
      authID: 'auth-pat',
    )..setRoles([
        UserRoleAssignment(
          postID: 'future-post',
          roleID: 1,
          start: DateTime.now().add(const Duration(days: 2)),
          end: DateTime.now().add(const Duration(days: 2, hours: 1)),
          title: 'Welcome',
        ),
      ]);
    final head = EventHead(id: 'future-post', title: 'Sunday')
      ..setEventDate(DateTime.now().add(const Duration(days: 2)));

    SurveyTodoCache.instance.debugSetCount(2);
    await pumpTab(tester, user: user, heads: [head]);

    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
  });

  testWidgets('Personal tab badge hides when schedule and surveys are zero',
      (tester) async {
    final user = User(
      id: 'pat',
      forname: 'Pat',
      surname: 'Lee',
      authID: 'auth-pat',
    );
    SurveyTodoCache.instance.debugSetCount(0);
    await pumpTab(tester, user: user);

    expect(find.byType(Badge), findsNothing);
  });
}
