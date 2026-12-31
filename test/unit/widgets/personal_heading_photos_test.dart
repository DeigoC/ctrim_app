import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/landing_photo_urls.dart';
import 'package:ctrim_app/widgets/media/cached_image_widget.dart';
import 'package:ctrim_app/widgets/media/landing_photo_band.dart';
import 'package:ctrim_app/widgets/personal/personal_action_section.dart';
import 'package:ctrim_app/widgets/personal/personal_admin_section.dart';
import 'package:ctrim_app/widgets/personal/personal_devotionals_section.dart';
import 'package:ctrim_app/widgets/personal/personal_for_you_section.dart';
import 'package:ctrim_app/widgets/personal/personal_people_section.dart';
import 'package:ctrim_app/widgets/personal/personal_settings_entry.dart';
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
  });

  AppContext guestContext() => AppContext(
        prefInstance: prefs,
        cacheDir: null,
        appDir: null,
      );

  AppContext signedInAdminContext() {
    final me = User(
      id: 'admin',
      forname: 'Ada',
      surname: 'Admin',
      authID: 'auth-admin',
      isAreaAdmin: true,
    );
    return AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: me,
      allUsers: [me],
    );
  }

  Future<void> pumpSection(
    WidgetTester tester, {
    required Widget child,
    AppContext? appContext,
    Size size = const Size(400, 900),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    Widget home = Scaffold(body: child);
    if (appContext != null) {
      home = ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: home,
      );
    }

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 2));
    await tester.pump(const Duration(seconds: 3));
  }

  void expectHeadingSquare({
    required WidgetTester tester,
    required String title,
    required String rowMarker,
    required String url,
    required double side,
  }) {
    expect(find.byType(LandingPhotoBand), findsOneWidget);
    expect(
      tester.widget<CachedImageWidget>(find.byType(CachedImageWidget)).imageUrl,
      url,
    );
    final photo = tester.getRect(find.byType(LandingPhotoBand));
    expect(photo.width, side);
    expect(photo.height, side);
    expect(
      tester.getTopLeft(find.text(title).first).dy < photo.top,
      isTrue,
    );
    expect(photo.left < tester.getTopLeft(find.text(rowMarker)).dx, isTrue);
    expect(photo.top <= tester.getTopLeft(find.text(rowMarker)).dy, isTrue);
  }

  testWidgets('Surveys heading square sits left of the row', (tester) async {
    await pumpSection(
      tester,
      appContext: guestContext(),
      child: const PersonalSurveysSection(),
    );
    expectHeadingSquare(
      tester: tester,
      title: 'Surveys',
      rowMarker: 'Questions asked of you',
      url: LandingPhotoUrls.personalSurveys,
      side: LandingPhotoBand.headingSquarePhoneSide,
    );
  });

  testWidgets('Devotionals heading square sits left of the row',
      (tester) async {
    await pumpSection(
      tester,
      child: const PersonalDevotionalsSection(),
    );
    expectHeadingSquare(
      tester: tester,
      title: 'Devotionals',
      rowMarker: "Today's chapter and your notes",
      url: LandingPhotoUrls.personalDevotionals,
      side: LandingPhotoBand.headingSquarePhoneSide,
    );
  });

  testWidgets('For You heading square sits left of the guest list',
      (tester) async {
    final appContext = guestContext();
    await pumpSection(
      tester,
      appContext: appContext,
      child: PersonalForYouSection(
        appContext: appContext,
        layout: PersonalActionLayout.groupedList,
        onSignIn: () {},
      ),
    );
    expectHeadingSquare(
      tester: tester,
      title: 'For You',
      rowMarker: 'Sign In or Create Account',
      url: LandingPhotoUrls.personalForYou,
      side: LandingPhotoBand.headingSquarePhoneSide,
    );
  });

  testWidgets('People & Teams heading square sits left of the guest list',
      (tester) async {
    final appContext = guestContext();
    await pumpSection(
      tester,
      appContext: appContext,
      child: PersonalPeopleSection(
        appContext: appContext,
        layout: PersonalActionLayout.groupedList,
      ),
    );
    expectHeadingSquare(
      tester: tester,
      title: 'People & Teams',
      rowMarker: 'View Ministries',
      url: LandingPhotoUrls.personalPeopleAndTeams,
      side: LandingPhotoBand.headingSquarePhoneSide,
    );
  });

  testWidgets('wide heading square is min(⅓ of the section, 240)',
      (tester) async {
    await pumpSection(
      tester,
      size: const Size(800, 900),
      child: const PersonalDevotionalsSection(),
    );
    final expected = LandingPhotoBand.headingSquareSide(
      wide: true,
      sectionWidth: 800,
    );
    expect(expected, 240);
    expectHeadingSquare(
      tester: tester,
      title: 'Devotionals',
      rowMarker: "Today's chapter and your notes",
      url: LandingPhotoUrls.personalDevotionals,
      side: expected,
    );
  });

  testWidgets('wide For You keeps the icon grid beside the square',
      (tester) async {
    final appContext = guestContext();
    await pumpSection(
      tester,
      size: const Size(800, 900),
      appContext: appContext,
      child: PersonalForYouSection(
        appContext: appContext,
        layout: PersonalActionLayout.iconGrid,
        onSignIn: () {},
      ),
    );
    expectHeadingSquare(
      tester: tester,
      title: 'For You',
      rowMarker: 'Sign In or Create Account',
      url: LandingPhotoUrls.personalForYou,
      side: LandingPhotoBand.headingSquareSide(
        wide: true,
        sectionWidth: 800,
      ),
    );
    expect(find.byType(PersonalActionListTile), findsNothing);
  });

  testWidgets('Admin and Settings keep titles without a heading photo',
      (tester) async {
    final appContext = signedInAdminContext();
    await pumpSection(
      tester,
      appContext: appContext,
      child: Column(
        children: [
          PersonalAdminSection(
            appContext: appContext,
            onViewTemplates: () {},
            onManageUserLocations: () {},
            onNotificationSchedules: () {},
            onSeasonProgrammes: () {},
            onSharedMediaFolders: () {},
            onManageDevotionals: () {},
          ),
          const PersonalSettingsEntry(),
        ],
      ),
    );

    expect(find.text('Admin Tools'), findsOneWidget);
    expect(find.text('Settings'), findsWidgets);
    expect(find.byType(LandingPhotoBand), findsNothing);
  });
}
