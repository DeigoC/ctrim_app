import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/models/post_template.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/cell_groups/cell_groups_list_tab.dart';
import 'package:ctrim_app/pages/events/events_home.dart';
import 'package:ctrim_app/pages/events/post_templates/select_post_template_page.dart';
import 'package:ctrim_app/pages/personal/view_all_users_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cell_group_roster_cache.dart';
import 'package:ctrim_app/utility/event_context.dart';
import 'package:ctrim_app/utility/uk_postcode_lookup.dart';
import 'package:ctrim_app/utility/users_repository.dart';
import 'package:ctrim_app/widgets/common/listing_feed_fade.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'hasSeenBulletinDialog': true,
    });
    prefs = await SharedPreferences.getInstance();
    CellGroupRosterCache.resetForTesting();
    UsersRepository.resetFetchInflight();
    debugLoadPostTemplates = null;
  });

  tearDown(() {
    CellGroupRosterCache.resetForTesting();
    UsersRepository.resetFetchInflight();
    debugLoadPostTemplates = null;
  });

  double sliverFadeValue(WidgetTester tester) {
    return tester
        .widget<SliverFadeTransition>(find.byType(SliverFadeTransition).first)
        .opacity
        .value;
  }

  double boxFadeValue(WidgetTester tester) {
    return tester
        .widget<FadeTransition>(
          find.byKey(const ValueKey<String>('listing-feed-fade-box')),
        )
        .opacity
        .value;
  }

  Future<void> pumpApp(
    WidgetTester tester, {
    required AppContext appContext,
    required Widget home,
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: home,
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('bulletin settled flag fades the feed in', (tester) async {
    final scrollController = ScrollController();
    addTearDown(scrollController.dispose);
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
    );

    await pumpApp(
      tester,
      appContext: appContext,
      home: Scaffold(
        body: ViewEventsHome(
          scrollController: scrollController,
          rebuildFunction: () {},
        ),
      ),
    );

    expect(find.text('Loading the bulletin…'), findsOneWidget);
    expect(sliverFadeValue(tester), 1);

    appContext.setAllEventHeads([
      EventHead(id: 'post-1', title: 'Sunday gathering', location: 'Belfast')
        ..setEventDate(DateTime(2026, 12, 31, 10))
        ..setRecentDate(DateTime(2026, 12, 30, 10)),
    ]);
    await tester.pump();

    expect(find.text('Sunday gathering'), findsOneWidget);
    expect(sliverFadeValue(tester), lessThan(1));
  });

  testWidgets('people first letter fades; a second letter does not',
      (tester) async {
    final me = User(
      id: 'me',
      forname: 'Pat',
      surname: 'Admin',
      location: 'Belfast',
      authID: 'me',
    );
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: me,
      allUsers: [
        me,
        User(
          id: 'alice',
          forname: 'Alice',
          surname: 'Adams',
          location: 'Belfast',
          authID: 'alice',
        ),
        User(
          id: 'alicia',
          forname: 'Alicia',
          surname: 'Brown',
          location: 'Belfast',
          authID: 'alicia',
        ),
      ],
    );

    await pumpApp(
      tester,
      appContext: appContext,
      home: const ViewAllUsersPage(),
    );
    await tester.pump();

    expect(find.text('Alice Adams'), findsOneWidget);
    expect(sliverFadeValue(tester), 1);

    await tester.tap(find.byIcon(Icons.search));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'A');
    await tester.pump();

    expect(sliverFadeValue(tester), lessThan(1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(sliverFadeValue(tester), 1);
    expect(find.text('Alice Adams'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Al');
    await tester.pump();
    expect(sliverFadeValue(tester), 1);
    expect(find.text('Alice Adams'), findsOneWidget);
  });

  testWidgets('cell-group lookup keeps the current cards on screen',
      (tester) async {
    final pending = Completer<UkPostcodeGeo>();
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      allCellGroups: [
        CellGroup(
          id: 'youth',
          name: 'Youth group',
          location: 'Belfast',
          postcode: 'BT9 6AB',
          latitude: 54.58,
          longitude: -5.93,
        ),
        CellGroup(
          id: 'hope',
          name: 'Hope group',
          location: 'Belfast',
          postcode: 'BT1 1AA',
          latitude: 54.60,
          longitude: -5.93,
        ),
      ],
    );

    await pumpApp(
      tester,
      appContext: appContext,
      home: Scaffold(
        body: CellGroupsListTab(
          loading: false,
          error: null,
          onRefresh: () async {},
          postcodeLookup: _HeldPostcodeLookup(pending),
        ),
      ),
    );

    expect(find.textContaining('Youth group'), findsOneWidget);
    expect(find.textContaining('Hope group'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'BT9');
    await tester.pump();
    expect(find.textContaining('Youth group'), findsOneWidget);
    expect(find.textContaining('Hope group'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.textContaining('Youth group'), findsOneWidget);
    expect(find.textContaining('Hope group'), findsOneWidget);

    pending.complete(
      const UkPostcodeGeo(label: 'BT9', latitude: 54.58, longitude: -5.93),
    );
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('Youth group'), findsOneWidget);
  });

  testWidgets('template location change fades the list', (tester) async {
    debugLoadPostTemplates = () async => [
          PostTemplate.fromMap(false, 'sunday', {
            'Title': 'Sunday Belfast',
            'Description': '',
            'HeadTitle': 'Sunday Belfast',
            'Body': r'[{"insert":"Hello\n"}]',
            'Location': 'Belfast',
            'Category': PostTemplateCategory.service.firestoreValue,
            'Topics': <String>[],
            'TagIDs': <String>[],
            'CellGroupIDs': <String>[],
            'ExpectedAttendeeUserIDs': <String>[],
            'Contributors': [],
            'AllDay': false,
            'Online': false,
            'Address': '',
            'MapLink': '',
            'Media': [],
            'HeadMedia': <Map<String, dynamic>>[],
            'Roles': <Map<String, dynamic>>[],
          }),
          PostTemplate.fromMap(false, 'midweek', {
            'Title': 'Midweek Portadown',
            'Description': '',
            'HeadTitle': 'Midweek Portadown',
            'Body': r'[{"insert":"Hello\n"}]',
            'Location': 'Portadown',
            'Category': PostTemplateCategory.service.firestoreValue,
            'Topics': <String>[],
            'TagIDs': <String>[],
            'CellGroupIDs': <String>[],
            'ExpectedAttendeeUserIDs': <String>[],
            'Contributors': [],
            'AllDay': false,
            'Online': false,
            'Address': '',
            'MapLink': '',
            'Media': [],
            'HeadMedia': <Map<String, dynamic>>[],
            'Roles': <Map<String, dynamic>>[],
          }),
        ];

    final leader = User(
      id: 'leader',
      forname: 'Lee',
      surname: 'Leader',
      location: 'Belfast',
      authID: 'leader',
      isLeader: true,
    );
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: leader,
    );

    await pumpApp(
      tester,
      appContext: appContext,
      home: SelectPostTemplatePage(
        eventContext: EventContext.adding(currentUserID: leader.id),
      ),
    );
    await tester.pump();
    await tester.pump();

    expect(find.text('Belfast'), findsOneWidget);
    expect(boxFadeValue(tester), 1);

    await tester.tap(find.widgetWithText(FilterChip, 'Portadown'));
    await tester.pump();
    expect(boxFadeValue(tester), lessThan(1));
  });
}

class _HeldPostcodeLookup extends UkPostcodeLookup {
  _HeldPostcodeLookup(this.pending);

  final Completer<UkPostcodeGeo> pending;

  @override
  Future<UkPostcodeGeo> lookup(
    String raw, {
    bool allowOutcode = true,
  }) {
    return pending.future;
  }
}
