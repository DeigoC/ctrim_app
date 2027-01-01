import 'dart:async';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/models/devotional_plan.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/personal/devotionals_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cell_group_roster_cache.dart';
import 'package:ctrim_app/utility/devotional_london_date.dart';
import 'package:ctrim_app/utility/devotional_session_cache.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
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
  final admin = User(
    id: 'admin-1',
    forname: 'Ada',
    surname: 'Admin',
    authID: 'auth-admin',
    isAreaAdmin: true,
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
    debugDevotionalFetchJournal = ({
      required String userId,
      required String date,
    }) async =>
        null;
    debugDevotionalFetchProgress = ({
      required String userId,
      required Iterable<String> dates,
    }) async =>
        {};
    debugDevotionalFetchDays = (dates) async => {
          for (final date in dates)
            date: DevotionalDay(
              date: date,
              bookIndex: 42,
              chapter: 13,
              bookName: 'John',
            ),
        };
    debugDevotionalOptIn = () async {};
    debugDevotionalSaveReminder = ({
      required bool enabled,
      required String time,
    }) async {};
    debugDevotionalSaveDraft = ({
      required String userId,
      required String date,
      required List<dynamic> body,
    }) async {};
    debugDevotionalSubmit = ({
      required String userId,
      required String date,
      required List<dynamic> body,
    }) async {};
    debugDevotionalOpenChapter = ({required bool gateway}) async => true;
  });

  tearDown(() {
    DevotionalSessionCache.resetForTesting();
    CellGroupRosterCache.invalidate();
    debugDevotionalFetchPlan = null;
    debugDevotionalFetchMember = null;
    debugDevotionalFetchDay = null;
    debugDevotionalFetchJournal = null;
    debugDevotionalFetchProgress = null;
    debugDevotionalFetchDays = null;
    debugDevotionalOptIn = null;
    debugDevotionalSaveReminder = null;
    debugDevotionalSaveDraft = null;
    debugDevotionalSubmit = null;
    debugDevotionalOpenChapter = null;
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
        child: MaterialApp(
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            FlutterQuillLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: DevotionalsPage(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('a member who has not opted in can start the journal',
      (tester) async {
    await pumpPage(tester, user: member);
    expect(find.text('Keep a journal here'), findsOneWidget);
    expect(find.text('Start my journal'), findsOneWidget);
    expect(find.byTooltip('Share PDF'), findsNothing);
  });

  testWidgets('an opted-in member sees today\'s chapter', (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    await pumpPage(tester, user: member);
    expect(find.text('John 13'), findsWidgets);
    expect(find.text('Read John 13'), findsOneWidget);
    expect(find.text('NIVUK'), findsOneWidget);
    expect(find.text('Your notes'), findsOneWidget);
    expect(find.byTooltip('Share PDF'), findsOneWidget);
    expect(
      find.text(
        'You can insert an image using the insert image button in the toolbar.',
      ),
      findsOneWidget,
    );
    expect(
      find.byTooltip('Insert image').evaluate().isNotEmpty ||
          find.byTooltip('Insert image from URL').evaluate().isNotEmpty,
      isTrue,
    );
    expect(find.text('Daily reminder'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Read John 13')).dy <
          tester.getTopLeft(find.text('Daily reminder')).dy,
      isTrue,
    );
    expect(
      tester.getTopLeft(find.text('Daily reminder')).dy <
          tester.getTopLeft(find.text('Your notes')).dy,
      isTrue,
    );

    await tester.ensureVisible(find.text('Submit'));
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('NKJV'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Submit'));
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Submit'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('saving a draft stays on the journal and shows progress',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    final gate = Completer<void>();
    debugDevotionalSaveDraft = ({
      required String userId,
      required String date,
      required List<dynamic> body,
    }) =>
        gate.future;
    await pumpPage(tester, user: member);
    await tester.ensureVisible(find.text('Save draft'));
    await tester.pump();
    await tester.tap(find.text('Save draft'));
    await tester.pump();
    expect(find.text('Saving draft…'), findsOneWidget);
    expect(find.text('Loading your journal…'), findsNothing);
    expect(find.text('Save draft'), findsNothing);
    gate.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Draft saved'), findsOneWidget);
    expect(find.text('Save draft'), findsOneWidget);
    expect(find.text('Draft'), findsWidgets);
    expect(find.text('Loading your journal…'), findsNothing);
  });

  testWidgets('an opted-in member can turn the daily reminder on',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    var savedEnabled = false;
    var savedTime = '';
    debugDevotionalSaveReminder = ({
      required bool enabled,
      required String time,
    }) async {
      savedEnabled = enabled;
      savedTime = time;
    };
    await pumpPage(tester, user: member);
    await tester.ensureVisible(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(savedEnabled, isTrue);
    expect(savedTime, '07:00');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('On at 07:00'), findsOneWidget);
    expect(find.text('Remind me at 07:00'), findsOneWidget);
    await tester.ensureVisible(find.text('Daily reminder'));
    expect(
      tester.getTopLeft(find.text('Your notes')).dy <
          tester.getTopLeft(find.text('Daily reminder')).dy,
      isTrue,
    );
  });

  testWidgets('a set daily reminder sits below the journal', (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
          reminderEnabled: true,
          reminderTime: '07:00',
        );
    await pumpPage(tester, user: member);
    expect(find.text('On at 07:00'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Read John 13')).dy <
          tester.getTopLeft(find.text('Your notes')).dy,
      isTrue,
    );
    await tester.ensureVisible(find.text('Daily reminder'));
    expect(
      tester.getTopLeft(find.text('Your notes')).dy <
          tester.getTopLeft(find.text('Daily reminder')).dy,
      isTrue,
    );
  });

  testWidgets('opening the chapter brings Your notes above Read',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    await pumpPage(tester, user: member);
    await tester.ensureVisible(find.text('Read John 13'));
    await tester.pump();
    await tester.tap(find.text('Read John 13'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text('Your notes'));
    await tester.pump();
    await tester.ensureVisible(find.text('Read John 13'));
    await tester.pump();
    expect(
      tester.getTopLeft(find.text('Your notes')).dy <
          tester.getTopLeft(find.text('Read John 13')).dy,
      isTrue,
    );
    expect(
      tester.getTopLeft(find.text('Your notes')).dy <
          tester.getTopLeft(find.text('Daily reminder')).dy,
      isTrue,
    );
    expect(
      tester.getTopLeft(find.text('Daily reminder')).dy <
          tester.getTopLeft(find.text('Read John 13')).dy,
      isTrue,
    );
  });

  testWidgets('an area admin journal page stays on writing', (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: admin.id,
          authId: admin.authID,
          optedInAt: DateTime.now(),
        );
    await pumpPage(tester, user: admin);
    expect(find.text('Your notes'), findsOneWidget);
    expect(find.text('Reading plan'), findsNothing);
    expect(find.text('Set the reading plan'), findsNothing);
    expect(find.text('Who has submitted'), findsNothing);
    expect(find.text('See who has submitted'), findsNothing);
    expect(find.text('Manage devotionals'), findsNothing);
  });

  testWidgets('a cached journal paints without the loading screen',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    await pumpPage(tester, user: member);
    expect(find.text('John 13'), findsWidgets);

    final gate = Completer<DevotionalPlan?>();
    debugDevotionalFetchPlan = () => gate.future;
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: member,
      allCellGroups: [group],
    );
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            FlutterQuillLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: DevotionalsPage(),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Loading your journal…'), findsNothing);
    expect(find.text('John 13'), findsWidgets);
    expect(find.text('Read John 13'), findsOneWidget);
    gate.complete(
      DevotionalPlan(
        startBookIndex: 42,
        startChapter: 13,
        startDate: today,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('John 13'), findsWidgets);
  });

  testWidgets('recent days starts at three dates and expands to the week',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    await pumpPage(tester, user: member);
    final hiddenDate = DevotionalLondonDate.addDays(today, -4);
    final hiddenParsed = DevotionalLondonDate.parseIso(hiddenDate)!;
    final hiddenLabel = DateFormat.MMMEd().format(
      DateTime(hiddenParsed.year, hiddenParsed.month, hiddenParsed.day),
    );
    await tester.ensureVisible(find.text('Recent days'));
    await tester.pump();
    expect(find.text('Today'), findsWidgets);
    expect(find.text('Show more days'), findsOneWidget);
    expect(find.text(hiddenLabel), findsNothing);
    await tester.tap(find.text('Show more days'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.ensureVisible(find.text(hiddenLabel));
    expect(find.text(hiddenLabel), findsOneWidget);
    expect(find.text('Show fewer days'), findsOneWidget);
    await tester.ensureVisible(find.text('Show fewer days'));
    await tester.pump();
    await tester.tap(find.text('Show fewer days'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(hiddenLabel), findsNothing);
    expect(find.text('Show more days'), findsOneWidget);
  });

  testWidgets('a member with no group sees the start gate', (tester) async {
    CellGroupRosterCache.put(group.id, CellGroupRoster());
    await pumpPage(tester, user: member);
    expect(find.text('Join a cell group to begin'), findsOneWidget);
    expect(find.text('Start my journal'), findsNothing);
  });
}
