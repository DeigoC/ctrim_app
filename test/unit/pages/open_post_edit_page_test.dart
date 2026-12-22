import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/events/open_post_edit_page.dart';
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

  Future<AppContext> pumpEdit(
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
      initialLocation: '/post/post-42/edit',
      routes: [
        GoRoute(
          path: '/post/:id',
          builder: (_, __) => const Scaffold(body: Text('View post')),
        ),
        GoRoute(
          path: '/post/:id/edit',
          builder: (_, state) => OpenPostEditPage(
            postId: state.pathParameters['id'] ?? '',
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

  testWidgets('a guest sees the sign-in prompt and not the post',
      (tester) async {
    await pumpEdit(tester);

    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Edit post'), findsOneWidget);
    expect(find.text('View post'), findsNothing);
    expect(find.text('You cannot open this page'), findsNothing);
  });

  testWidgets('signing in keeps the guest prompt until the session updates',
      (tester) async {
    final appContext = await pumpEdit(tester);
    expect(find.text('Sign in to continue'), findsOneWidget);

    appContext.setCurrentUser(
      User(id: 'pat', forname: 'Pat', surname: 'Lee'),
    );
    await tester.pump();

    expect(find.text('Sign in to continue'), findsNothing);
    expect(find.text('Edit post'), findsOneWidget);
  });

  testWidgets('Home on a cold edit link opens the post', (tester) async {
    await pumpEdit(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('View post'), findsOneWidget);
  });
}
