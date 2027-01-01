import 'dart:async';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/models/devotional_plan.dart';
import 'package:ctrim_app/models/survey_request.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/devotionals/devotionals_overview_tab.dart';
import 'package:ctrim_app/pages/personal/devotionals_page.dart';
import 'package:ctrim_app/pages/personal/my_surveys_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cell_group_roster_cache.dart';
import 'package:ctrim_app/utility/devotional_london_date.dart';
import 'package:ctrim_app/utility/devotional_session_cache.dart';
import 'package:ctrim_app/utility/landing_photo_urls.dart';
import 'package:ctrim_app/utility/survey_session_cache.dart';
import 'package:ctrim_app/utility/survey_todo_cache.dart';
import 'package:ctrim_app/widgets/information/hub_intro_panel.dart';
import 'package:ctrim_app/widgets/media/cached_image_widget.dart';
import 'package:ctrim_app/widgets/media/landing_photo_band.dart';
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
  final member = User(
    id: 'member-1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-member',
  );
  final assigned = SurveyRequest(
    id: 'ask-1',
    cellGroupId: 'cg-1',
    title: 'Assigned night',
    recipientIds: const ['member-1'],
    recipientAuthIds: const ['auth-member'],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    SurveyTodoCache.debugHoldCount = true;
    SurveySessionCache.resetForTesting();
    DevotionalSessionCache.resetForTesting();
    CellGroupRosterCache.put(
      group.id,
      CellGroupRoster(
        members: [
          CellGroupRosterMember(userId: member.id, displayName: 'Mel Member'),
        ],
      ),
    );
    debugPersonalFetchAssigned = (_) async => [assigned];
    debugPersonalFetchManaged = (_) async => const [];
    debugPersonalFetchAll = () async => const [];
    debugPersonalFetchShared = () async => const [];
    debugPersonalFetchProgress = ({
      required String surveyId,
      required String userId,
    }) async =>
        null;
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
    DevotionalSessionCache.resetForTesting();
    CellGroupRosterCache.invalidate();
    debugDevotionalFetchPlan = null;
    debugDevotionalFetchMember = null;
    debugDevotionalFetchDay = null;
    debugDevotionalFetchJournal = null;
    debugDevotionalFetchProgress = null;
    debugDevotionalFetchDays = null;
  });

  Future<void> pumpSurveys(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MySurveysPage(),
        ),
      ),
    );
    if (settle) {
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    } else {
      await tester.pump();
    }
  }

  Future<void> pumpDevotionals(
    WidgetTester tester, {
    Size size = const Size(400, 900),
    bool settle = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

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
          home: Scaffold(
            body: CustomScrollView(
              slivers: [
                const SliverAppBar(title: Text('Devotionals')),
                SliverFillRemaining(
                  child: DevotionalsOverviewTab(onOpenJournal: () {}),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (settle) {
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    } else {
      await tester.pump();
    }
  }

  void expectHero(
    WidgetTester tester, {
    required String url,
    required Alignment alignment,
    required double height,
    required String title,
  }) {
    expect(find.byType(LandingPhotoBand), findsOneWidget);
    expect(find.byType(HubIntroPanel), findsNothing);
    expect(find.widgetWithText(SliverAppBar, title), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(LandingPhotoBand),
        matching: find.text(title),
      ),
      findsNothing,
    );
    final band = tester.widget<LandingPhotoBand>(find.byType(LandingPhotoBand));
    expect(band.imageUrl, url);
    expect(band.height, height);
    expect(band.alignment, alignment);
    expect(band.showWarmBottomGradient, isTrue);
    expect(tester.getSize(find.byType(LandingPhotoBand)).height, height);
    final image =
        tester.widget<CachedImageWidget>(find.byType(CachedImageWidget));
    expect(image.alignment, alignment);
    expect(image.fit, BoxFit.cover);
  }

  testWidgets('Surveys landing shows a left-crop hero on a phone list',
      (tester) async {
    await pumpSurveys(tester);
    expectHero(
      tester,
      url: LandingPhotoUrls.surveysLanding,
      alignment: Alignment.centerLeft,
      height: LandingPhotoBand.landingHeroPhoneHeight,
      title: 'Surveys',
    );
    expect(find.text('Assigned night'), findsOneWidget);
  });

  testWidgets('Surveys landing hero is 320 on a wide window', (tester) async {
    await pumpSurveys(tester, size: const Size(900, 900));
    expectHero(
      tester,
      url: LandingPhotoUrls.surveysLanding,
      alignment: Alignment.centerLeft,
      height: LandingPhotoBand.landingHeroWideHeight,
      title: 'Surveys',
    );
  });

  testWidgets('Surveys landing keeps the hero on an empty inbox',
      (tester) async {
    debugPersonalFetchAssigned = (_) async => const [];
    await pumpSurveys(tester);
    expectHero(
      tester,
      url: LandingPhotoUrls.surveysLanding,
      alignment: Alignment.centerLeft,
      height: LandingPhotoBand.landingHeroPhoneHeight,
      title: 'Surveys',
    );
    expect(find.text('Nothing to answer'), findsOneWidget);
  });

  testWidgets('Surveys landing skips the hero while loading', (tester) async {
    final hold = Completer<List<SurveyRequest>>();
    debugPersonalFetchAssigned = (_) => hold.future;
    await pumpSurveys(tester, settle: false);
    await tester.pump();
    expect(find.text('Loading surveys…'), findsOneWidget);
    expect(find.byType(LandingPhotoBand), findsNothing);
    hold.complete([assigned]);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LandingPhotoBand), findsOneWidget);
  });

  testWidgets('Surveys landing skips the hero on a load error', (tester) async {
    debugPersonalFetchAssigned = (_) async => throw Exception('offline');
    await pumpSurveys(tester);
    expect(find.byType(LandingPhotoBand), findsNothing);
    expect(find.text('Assigned night'), findsNothing);
  });

  testWidgets('Devotionals landing shows a centre-crop hero on opt-in',
      (tester) async {
    await pumpDevotionals(tester);
    expectHero(
      tester,
      url: LandingPhotoUrls.devotionalsLanding,
      alignment: Alignment.center,
      height: LandingPhotoBand.landingHeroPhoneHeight,
      title: 'Devotionals',
    );
    expect(find.text('Keep a journal here'), findsOneWidget);
  });

  testWidgets('Devotionals landing hero is 320 on a wide window',
      (tester) async {
    await pumpDevotionals(tester, size: const Size(900, 900));
    expectHero(
      tester,
      url: LandingPhotoUrls.devotionalsLanding,
      alignment: Alignment.center,
      height: LandingPhotoBand.landingHeroWideHeight,
      title: 'Devotionals',
    );
  });

  testWidgets('Devotionals landing keeps the hero when opted in',
      (tester) async {
    debugDevotionalFetchMember = (_) async => DevotionalMember(
          userId: member.id,
          authId: member.authID,
          optedInAt: DateTime.now(),
        );
    await pumpDevotionals(tester);
    expectHero(
      tester,
      url: LandingPhotoUrls.devotionalsLanding,
      alignment: Alignment.center,
      height: LandingPhotoBand.landingHeroPhoneHeight,
      title: 'Devotionals',
    );
    expect(find.text('John 13'), findsWidgets);
    expect(find.text('Read John 13'), findsOneWidget);
  });

  testWidgets('Devotionals landing skips the hero while loading',
      (tester) async {
    final hold = Completer<DevotionalPlan?>();
    debugDevotionalFetchPlan = () => hold.future;
    await pumpDevotionals(tester, settle: false);
    await tester.pump();
    expect(find.text('Loading devotionals…'), findsOneWidget);
    expect(find.byType(LandingPhotoBand), findsNothing);
    hold.complete(
      DevotionalPlan(
        startBookIndex: 42,
        startChapter: 13,
        startDate: today,
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LandingPhotoBand), findsOneWidget);
  });

  testWidgets('Devotionals landing skips the hero on a load error',
      (tester) async {
    debugDevotionalFetchPlan = () async => throw Exception('offline');
    await pumpDevotionals(tester);
    expect(find.byType(LandingPhotoBand), findsNothing);
    expect(find.text('Keep a journal here'), findsNothing);
  });
}
