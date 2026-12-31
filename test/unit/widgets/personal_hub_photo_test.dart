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
import 'package:ctrim_app/widgets/personal/personal_profile_card.dart';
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

  void expectHubPhoto(WidgetTester tester, {required double height}) {
    expect(find.byType(LandingPhotoBand), findsOneWidget);
    expect(
      tester.widget<CachedImageWidget>(find.byType(CachedImageWidget)).imageUrl,
      LandingPhotoUrls.personalHub,
    );
    final photo = tester.getRect(find.byType(LandingPhotoBand));
    expect(photo.height, height);
    expect(photo.width, greaterThan(height));
  }

  testWidgets('signed-in profile paints one greeting photo above Hi',
      (tester) async {
    final appContext = signedInAdminContext();
    await pumpSection(
      tester,
      appContext: appContext,
      child: PersonalProfileCard(appContext: appContext, wide: false),
    );

    expectHubPhoto(
      tester,
      height: LandingPhotoBand.personalHubPhoneHeight,
    );
    expect(find.text('Hi, Ada!'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byType(LandingPhotoBand)).dy <
          tester.getTopLeft(find.text('Hi, Ada!')).dy,
      isTrue,
    );
  });

  testWidgets('guest profile paints the same greeting photo', (tester) async {
    final appContext = guestContext();
    await pumpSection(
      tester,
      appContext: appContext,
      child: PersonalProfileCard(appContext: appContext, wide: false),
    );

    expectHubPhoto(
      tester,
      height: LandingPhotoBand.personalHubPhoneHeight,
    );
    expect(find.text('Welcome to CTRIM'), findsOneWidget);
  });

  testWidgets('wide greeting photo is 240 tall', (tester) async {
    final appContext = signedInAdminContext();
    await pumpSection(
      tester,
      size: const Size(800, 900),
      appContext: appContext,
      child: PersonalProfileCard(appContext: appContext, wide: true),
    );

    expectHubPhoto(
      tester,
      height: LandingPhotoBand.personalHubWideHeight,
    );
  });

  testWidgets('Surveys, Devotionals, For You, and People stay lists',
      (tester) async {
    final guest = guestContext();
    await pumpSection(
      tester,
      appContext: guest,
      child: Column(
        children: [
          const PersonalSurveysSection(),
          const PersonalDevotionalsSection(),
          PersonalForYouSection(
            appContext: guest,
            layout: PersonalActionLayout.groupedList,
            onSignIn: () {},
          ),
          PersonalPeopleSection(
            appContext: guest,
            layout: PersonalActionLayout.groupedList,
          ),
        ],
      ),
    );

    expect(find.text('Surveys'), findsWidgets);
    expect(find.text('Devotionals'), findsWidgets);
    expect(find.text('For You'), findsOneWidget);
    expect(find.text('People & Teams'), findsOneWidget);
    expect(find.byType(LandingPhotoBand), findsNothing);
    expect(find.byType(PersonalActionListTile), findsWidgets);
  });

  testWidgets('wide For You keeps the icon grid without a heading photo',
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

    expect(find.text('For You'), findsOneWidget);
    expect(find.byType(LandingPhotoBand), findsNothing);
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
