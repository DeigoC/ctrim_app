import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/events/add_event_page.dart';
import 'package:ctrim_app/pages/events/create_post_permalink_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  Future<void> pumpCreate(
    WidgetTester tester, {
    required String location,
  }) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final leader = User(
      id: 'ada',
      forname: 'Ada',
      surname: 'Leader',
      isLeader: true,
    );
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: leader,
      allUsers: [leader],
    );
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/bulletin',
          builder: (_, __) => const Scaffold(body: Text('Bulletin')),
        ),
        GoRoute(
          path: '/posts/new',
          builder: (_, state) => CreatePostPermalinkPage.forTemplate(
            templateId: state.uri.queryParameters['template'],
            cellGroupId: state.uri.queryParameters['cellGroup'],
            parentId: state.uri.queryParameters['parent'],
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      ChangeNotifierProvider<AppContext>.value(
        value: appContext,
        child: MaterialApp.router(
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a create link without a template fails closed', (tester) async {
    await pumpCreate(tester, location: '/posts/new');
    await tester.pumpAndSettle();

    expect(
      find.text('This link needs a template before a post can be created.'),
      findsOneWidget,
    );
    expect(find.byType(AddEventPage), findsNothing);
  });

  testWidgets('template=blank opens a blank draft without fetching',
      (tester) async {
    await pumpCreate(tester, location: '/posts/new?template=blank');
    await tester.pumpAndSettle();

    expect(find.byType(AddEventPage), findsOneWidget);
    expect(find.text('Blank Template'), findsWidgets);
    expect(find.text('This template could not be found.'), findsNothing);
  });
}
