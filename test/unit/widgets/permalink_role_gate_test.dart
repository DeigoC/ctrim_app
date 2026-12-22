import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/widgets/common/permalink_role_gate.dart';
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

  Future<AppContext> pumpGate(
    WidgetTester tester, {
    User? user,
  }) async {
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: user,
    );
    final router = GoRouter(
      initialLocation: '/posts/new',
      routes: [
        GoRoute(
          path: '/bulletin',
          builder: (_, __) => const Scaffold(body: Text('Bulletin')),
        ),
        GoRoute(
          path: '/posts/new',
          builder: (_, __) => PermalinkRoleGate(
            pageTitle: 'New post',
            allow: (viewer) => viewer.canManagePostTemplates,
            deniedMessage: 'Only leaders can create posts from this link.',
            builder: (_) => const Scaffold(body: Text('Create form')),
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
    await tester.pumpAndSettle();
    return appContext;
  }

  testWidgets('a guest sees the sign-in prompt', (tester) async {
    await pumpGate(tester);

    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Create form'), findsNothing);
    expect(find.text('You cannot open this page'), findsNothing);
  });

  testWidgets('a signed-in member without Leader sees the denied page',
      (tester) async {
    await pumpGate(
      tester,
      user: User(id: 'pat', forname: 'Pat', surname: 'Lee'),
    );

    expect(find.text('You cannot open this page'), findsOneWidget);
    expect(
      find.text('Only leaders can create posts from this link.'),
      findsOneWidget,
    );
    expect(find.text('Create form'), findsNothing);
    expect(find.byIcon(Icons.home_outlined), findsOneWidget);
  });

  testWidgets('a Leader sees the form', (tester) async {
    await pumpGate(
      tester,
      user: User(
        id: 'ada',
        forname: 'Ada',
        surname: 'Leader',
        isLeader: true,
      ),
    );

    expect(find.text('Create form'), findsOneWidget);
    expect(find.text('Sign in to continue'), findsNothing);
    expect(find.text('You cannot open this page'), findsNothing);
  });

  testWidgets('signing in as a Leader on the URL reveals the form',
      (tester) async {
    final appContext = await pumpGate(tester);
    expect(find.text('Sign in to continue'), findsOneWidget);

    appContext.setCurrentUser(
      User(
        id: 'ada',
        forname: 'Ada',
        surname: 'Leader',
        isLeader: true,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Create form'), findsOneWidget);
  });

  testWidgets('signing in as a member without Leader shows the denied page',
      (tester) async {
    final appContext = await pumpGate(tester);
    expect(find.text('Sign in to continue'), findsOneWidget);

    appContext.setCurrentUser(
      User(id: 'pat', forname: 'Pat', surname: 'Lee'),
    );
    await tester.pumpAndSettle();

    expect(find.text('You cannot open this page'), findsOneWidget);
    expect(find.text('Create form'), findsNothing);
  });

  testWidgets('Home on the denied page opens the bulletin', (tester) async {
    await pumpGate(
      tester,
      user: User(id: 'pat', forname: 'Pat', surname: 'Lee'),
    );

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();

    expect(find.text('Bulletin'), findsOneWidget);
  });
}
