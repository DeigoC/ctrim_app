import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/personal/devotional_notes_page.dart';
import 'package:ctrim_app/pages/personal/devotional_review_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cell_group_roster_cache.dart';
import 'package:ctrim_app/utility/devotional_london_date.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_quill/flutter_quill.dart';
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
  final leader = User(
    id: 'lead-1',
    forname: 'Lee',
    surname: 'Leader',
    authID: 'auth-lead',
  );
  final member = User(
    id: 'u1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-1',
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    CellGroupRosterCache.put(
      group.id,
      CellGroupRoster(
        members: [
          CellGroupRosterMember(userId: member.id, displayName: 'Mel Member'),
        ],
      ),
    );
    debugDevotionalReviewRefreshNoteReaders =
        ({String? userId, String? cellGroupId}) async {};
    debugDevotionalReviewFetchProgress = ({
      required String userId,
      required Iterable<String> dates,
    }) async {
      if (userId != member.id) return {};
      return {
        today: DevotionalProgress(
          date: today,
          startedAt: DateTime.now(),
          submittedAt: DateTime.now(),
        ),
      };
    };
    debugDevotionalRefreshNoteReaders =
        ({String? userId, String? cellGroupId}) async {};
    debugDevotionalNotesFetchJournal = ({
      required String userId,
      required String date,
    }) async {
      return DevotionalJournalEntry(
        date: date,
        body: const [
          {'insert': 'A private note\n'},
        ],
        submittedAt: DateTime.now(),
      );
    };
  });

  tearDown(() {
    CellGroupRosterCache.invalidate();
    debugDevotionalReviewRefreshNoteReaders = null;
    debugDevotionalReviewFetchProgress = null;
    debugDevotionalRefreshNoteReaders = null;
    debugDevotionalNotesFetchJournal = null;
  });

  Future<void> pumpReview(WidgetTester tester, {required User current}) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: AppContext(
          prefInstance: prefs,
          cacheDir: null,
          appDir: null,
          user: current,
          allUsers: [leader, member],
          allCellGroups: [group],
        ),
        child: MaterialApp(
          localizationsDelegates: const [
            ...AppLocalizations.localizationsDelegates,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
            FlutterQuillLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: DevotionalReviewPage(group: group),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
  }

  testWidgets('a listed leader sees the week grid and can open notes',
      (tester) async {
    await pumpReview(tester, current: leader);
    expect(find.text('Tuesday'), findsWidgets);
    expect(find.text('Mel Member'), findsOneWidget);
    expect(find.text('Submitted'), findsWidgets);

    await tester.ensureVisible(find.text('Submitted').first);
    await tester.pump();
    await tester.tap(find.text('Submitted').first);
    await tester.pumpAndSettle();
    expect(find.text('Open these notes?'), findsOneWidget);
    await tester.tap(find.text('Open notes'));
    await tester.pumpAndSettle();
    expect(find.text("Mel Member's notes"), findsOneWidget);
    expect(find.byType(DevotionalNotesPage), findsOneWidget);
    expect(find.text('Submitted'), findsWidgets);
  });

  testWidgets('a Leader who does not lead the group sees progress only',
      (tester) async {
    final otherLeader = User(
      id: 'lead-2',
      forname: 'Ora',
      surname: 'Other',
      authID: 'auth-other',
      isLeader: true,
    );
    await pumpReview(tester, current: otherLeader);
    expect(find.text('Mel Member'), findsOneWidget);
    await tester.ensureVisible(find.text('Submitted').first);
    await tester.pump();
    await tester.tap(find.text('Submitted').first);
    await tester.pumpAndSettle();
    expect(find.text('Open these notes?'), findsNothing);
  });
}
