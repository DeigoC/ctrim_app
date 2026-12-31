import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/cell_groups/cell_groups_overview_tab.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cell_group_roster_cache.dart';
import 'package:ctrim_app/utility/landing_photo_urls.dart';
import 'package:ctrim_app/widgets/information/hub_intro_panel.dart';
import 'package:ctrim_app/widgets/media/cached_image_widget.dart';
import 'package:ctrim_app/widgets/media/landing_photo_band.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    CellGroupRosterCache.resetForTesting();
  });

  tearDown(CellGroupRosterCache.resetForTesting);

  Future<void> pumpOverview(
    WidgetTester tester, {
    required AppContext appContext,
    required VoidCallback onBrowseGroups,
    Size size = const Size(400, 1200),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(
            useMaterial3: true,
            colorSchemeSeed: Colors.blue,
          ),
          home: Scaffold(
            body: CellGroupsOverviewTab(
              onBrowseGroups: onBrowseGroups,
              loadActivityMeetings: () async => const [],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump();
    // Overview photo retries a failed download on 1s, 2s, then 3s timers.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 3));
  }

  testWidgets('guest overview leads with find, collapses teaching, no activity',
      (tester) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
    );
    var browsed = false;

    await pumpOverview(
      tester,
      appContext: appContext,
      onBrowseGroups: () => browsed = true,
    );

    expect(find.text('Life in small groups'), findsOneWidget);
    expect(find.byType(LandingPhotoBand), findsOneWidget);
    expect(
      tester.widget<CachedImageWidget>(find.byType(CachedImageWidget)).imageUrl,
      LandingPhotoUrls.cellGroupsOverview,
    );
    expect(find.text('Find a group'), findsOneWidget);
    expect(find.text('See active groups in the catalogue.'), findsOneWidget);
    expect(find.text('What a meeting is like'), findsOneWidget);
    // Collapsed until opened — teaching points stay off first paint.
    expect(find.text('Bible study'), findsNothing);
    expect(find.text('Care and prayer'), findsNothing);
    expect(find.text('Fellowship'), findsNothing);
    expect(find.text('Your group'), findsNothing);
    expect(find.text('Recent meetings'), findsNothing);
    expect(find.text('Meetings over time'), findsNothing);
    expect(find.text('More activity'), findsNothing);

    final photo = tester.getRect(find.byType(LandingPhotoBand));
    final headline = tester.getRect(find.text('Life in small groups'));
    final intro = tester.getRect(
      find.text(
        'Small gatherings outside the main service — Bible study, care, prayer, and discipleship, usually in homes.',
      ),
    );
    final findIndex = tester.getTopLeft(find.text('Find a group')).dy;
    final meetingLikeIndex =
        tester.getTopLeft(find.text('What a meeting is like')).dy;
    expect(headline.top >= photo.top, isTrue);
    expect(intro.bottom <= photo.bottom, isTrue);
    expect(photo.bottom < findIndex, isTrue);
    expect(findIndex < meetingLikeIndex, isTrue);
    expect(photo.height, LandingPhotoBand.overviewPhoneHeight);
    expect(find.byType(HubIntroPanel), findsNothing);

    await tester.ensureVisible(find.text('What a meeting is like'));
    await tester.pump();
    await tester.tap(find.text('What a meeting is like'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Bible study'), findsOneWidget);
    expect(find.text('Care and prayer'), findsOneWidget);
    expect(find.text('Fellowship'), findsOneWidget);

    await tester.ensureVisible(find.text('Browse groups'));
    await tester.pump();
    await tester.tap(find.text('Browse groups'));
    await tester.pump();
    expect(browsed, isTrue);
  });

  testWidgets('signed-in member sees their group above browse', (tester) async {
    final leader = User(
      id: 'lead',
      forname: 'Pat',
      surname: 'Leader',
      authID: 'auth-lead',
    );
    final me = User(
      id: 'me',
      forname: 'Sam',
      surname: 'Member',
      authID: 'auth-me',
    );
    final group = CellGroup(
      id: 'cg-1',
      name: 'Riverside',
      leaderUserIds: const ['lead'],
    );
    CellGroupRosterCache.put(
      'cg-1',
      CellGroupRoster(
        members: [
          CellGroupRosterMember(userId: 'me'),
        ],
      ),
    );
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: me,
      allUsers: [me, leader],
      allCellGroups: [group],
    );

    await pumpOverview(
      tester,
      appContext: appContext,
      onBrowseGroups: () {},
    );

    expect(find.text('Your group'), findsOneWidget);
    expect(find.text('Riverside'), findsOneWidget);
    expect(find.text('Led by Pat Leader'), findsOneWidget);
    expect(find.text('Browse groups'), findsOneWidget);
    expect(find.text('Activity'), findsNothing);
    expect(find.text('Recent meetings'), findsNothing);
  });

  testWidgets('people who serve see activity with more collapsed',
      (tester) async {
    final me = User(
      id: 'me',
      forname: 'Pat',
      surname: 'Leader',
      authID: 'auth-me',
      isLeader: true,
    );
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: me,
      allUsers: [me],
    );

    await pumpOverview(
      tester,
      appContext: appContext,
      onBrowseGroups: () {},
    );

    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Recent meetings'), findsOneWidget);
    expect(find.text('More activity'), findsOneWidget);
    // Chart and secondary labels stay under More activity.
    expect(find.text('Meetings over time'), findsNothing);
    expect(find.text('Active groups'), findsNothing);

    await tester.ensureVisible(find.text('More activity'));
    await tester.pump();
    await tester.tap(find.text('More activity'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Meetings over time'), findsOneWidget);
    expect(find.text('Active groups'), findsOneWidget);
  });

  testWidgets('wide overview hero is 320 tall with the headline on the photo',
      (tester) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
    );

    await pumpOverview(
      tester,
      appContext: appContext,
      onBrowseGroups: () {},
      size: const Size(900, 1200),
    );

    final photo = tester.getRect(find.byType(LandingPhotoBand));
    expect(photo.height, LandingPhotoBand.overviewWideHeight);
    expect(
      tester.getTopLeft(find.text('Life in small groups')).dy >= photo.top,
      isTrue,
    );
    expect(find.byType(HubIntroPanel), findsNothing);
    expect(
      photo.bottom < tester.getTopLeft(find.text('Find a group')).dy,
      isTrue,
    );
  });
}
