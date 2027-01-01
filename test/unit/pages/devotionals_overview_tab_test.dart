import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/models/devotional_plan.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/devotionals/devotionals_overview_tab.dart';
import 'package:ctrim_app/pages/personal/devotionals_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cell_group_roster_cache.dart';
import 'package:ctrim_app/utility/devotional_london_date.dart';
import 'package:ctrim_app/utility/devotional_session_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;
  final today = DevotionalLondonDate.todayIso();
  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );
  final member = User(
    id: 'member-1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-member',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    DevotionalSessionCache.resetForTesting();
    CellGroupRosterCache.put(
      group.id,
      CellGroupRoster(
        members: [
          CellGroupRosterMember(userId: member.id, displayName: 'Mel Member'),
        ],
      ),
    );
    debugDevotionalFetchPlan = () async => DevotionalPlan(
          startBookIndex: 42,
          startChapter: 13,
          startDate: today,
        );
    debugDevotionalFetchMember = (_) async => null;
    debugDevotionalFetchDay = (_) async => DevotionalDay(
          date: today,
          bookIndex: 42,
          chapter: 13,
          bookName: 'John',
        );
    debugDevotionalFetchProgress = ({
      required String userId,
      required Iterable<String> dates,
    }) async =>
        {};
    debugDevotionalOptIn = () async {};
    debugDevotionalSaveReminder = ({
      required bool enabled,
      required String time,
    }) async {};
  });

  tearDown(() {
    DevotionalSessionCache.resetForTesting();
    CellGroupRosterCache.invalidate();
    debugDevotionalFetchPlan = null;
    debugDevotionalFetchMember = null;
    debugDevotionalFetchDay = null;
    debugDevotionalFetchProgress = null;
    debugDevotionalOptIn = null;
    debugDevotionalSaveReminder = null;
  });

  Future<AppContext> pumpOverview(
    WidgetTester tester, {
    User? user,
    VoidCallback? onOpenJournal,
  }) async {
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: DevotionalsOverviewTab(
              onOpenJournal: onOpenJournal ?? () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return appContext;
  }

  testWidgets('a guest sees teaching and a sign-in prompt', (tester) async {
    await pumpOverview(tester);
    expect(find.text('Read one chapter a day'), findsOneWidget);
    expect(find.text('Sign in to write'), findsOneWidget);
    expect(find.text('Keep a journal here'), findsNothing);
    expect(find.text('Daily reminder'), findsNothing);
  });

  testWidgets('an opted-in member sees today, status, and reminder',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    var opened = false;
    await pumpOverview(
      tester,
      user: member,
      onOpenJournal: () => opened = true,
    );
    expect(find.text('John 13'), findsOneWidget);
    expect(find.text('Read John 13'), findsOneWidget);
    expect(find.text('Daily reminder'), findsOneWidget);
    expect(find.text('Your notes'), findsNothing);
    await tester.tap(find.text('Read John 13'));
    await tester.pump();
    expect(opened, isTrue);
  });

  testWidgets('an opted-in member can turn the daily reminder on',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    var savedEnabled = false;
    debugDevotionalSaveReminder = ({
      required bool enabled,
      required String time,
    }) async {
      savedEnabled = enabled;
    };
    await pumpOverview(tester, user: member);
    await tester.ensureVisible(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(savedEnabled, isTrue);
    expect(find.text('On at 07:00'), findsOneWidget);
  });

  testWidgets('a guest who signs in then sees today, status, and reminder',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    final appContext = await pumpOverview(tester);
    expect(find.text('Sign in to write'), findsOneWidget);
    expect(find.text('Read John 13'), findsNothing);
    expect(find.text('Daily reminder'), findsNothing);

    appContext.setCurrentUser(member);
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.text('Sign in to write'), findsNothing);
    expect(find.text('John 13'), findsOneWidget);
    expect(find.text('Read John 13'), findsOneWidget);
    expect(find.text('Daily reminder'), findsOneWidget);
    expect(find.text('Join a cell group to begin'), findsNothing);
  });
}
