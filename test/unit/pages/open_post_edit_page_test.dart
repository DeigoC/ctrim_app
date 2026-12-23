import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/models/event/event_log.dart';
import 'package:ctrim_app/models/event/event_media.dart';
import 'package:ctrim_app/models/event/event_metadata.dart';
import 'package:ctrim_app/models/event/event_program.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/pages/events/open_post_edit_page.dart';
import 'package:ctrim_app/pages/events/open_post_page.dart';
import 'package:ctrim_app/pages/events/view_event_local_store.dart';
import 'package:ctrim_app/pages/events/view_event_page.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/event_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SharedPreferences prefs;

  const postId = 'post-42';
  const postTitle = 'Sunday Gathering';

  final author = User(id: 'author-1', forname: 'Ada', surname: 'Author');
  final contributor =
      User(id: 'contrib-1', forname: 'Cara', surname: 'Contributor');
  final member = User(id: 'member-1', forname: 'Mel', surname: 'Member');
  final leader = User(
    id: 'leader-1',
    forname: 'Lee',
    surname: 'Leader',
    isLeader: true,
  );

  setUp(() async {
    GoRouter.optionURLReflectsImperativeAPIs = true;
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  tearDown(() {
    debugReadCachedPostDataIfCurrent = null;
    ViewEventPage.debugCompleteSaveWithoutNetwork = false;
  });

  EventHead sampleHead() => EventHead(
        id: postId,
        title: postTitle,
        subtitle: 'Welcome',
      );

  List<String> cachedPostLines({
    required EventHead head,
    List<String> contributorUIDs = const [],
  }) {
    final context = EventContext.viewing(
      eventHead: head,
      currentUID: author.id,
    );
    context.setFetchedProgram(EventProgram());
    context.setFetchedMedia(EventMedia());
    context.setFetchedMetadata(EventMetadata(authorUID: author.id));
    if (contributorUIDs.isNotEmpty) {
      context.applyContributorUIDs(List<String>.from(contributorUIDs));
    }
    context.setFetchedLogs(EventLog({
      'uid': author.id,
      'log': 'Publication',
      'ts': DateTime.utc(2026, 12, 1),
    }));
    return context.transformPostToTxtFile('1.0.0').split('\n');
  }

  void seedCachedPost({
    required EventHead head,
    List<String> contributorUIDs = const [],
  }) {
    final lines = cachedPostLines(
      head: head,
      contributorUIDs: contributorUIDs,
    );
    debugReadCachedPostDataIfCurrent = ({
      required String postId,
      required DateTime recentDate,
    }) async {
      if (postId != head.id) return <String>[];
      return lines;
    };
  }

  EventHead? extraHead(GoRouterState state) {
    final extra = state.extra;
    final id = state.pathParameters['id'] ?? '';
    if (extra is EventHead && extra.id == id) return extra;
    return null;
  }

  Future<({AppContext appContext, GoRouter router})> pumpPost(
    WidgetTester tester, {
    User? user,
    String location = '/post/$postId/edit',
    List<String> contributorUIDs = const [],
  }) async {
    final head = sampleHead();
    seedCachedPost(head: head, contributorUIDs: contributorUIDs);
    final appContext = AppContext(
      prefInstance: prefs,
      cacheDir: null,
      appDir: null,
      user: user,
      heads: [head],
      allUsers: [author, contributor, member, leader],
    );
    final router = GoRouter(
      initialLocation: location,
      routes: [
        GoRoute(
          path: '/post/:id/edit',
          builder: (_, state) => OpenPostEditPage(
            postId: state.pathParameters['id'] ?? '',
            initialHead: extraHead(state),
          ),
        ),
        GoRoute(
          path: '/post/:id',
          builder: (_, state) => OpenPostPage(
            postId: state.pathParameters['id'] ?? '',
            initialHead: extraHead(state),
          ),
        ),
        GoRoute(
          path: '/bulletin',
          builder: (_, __) => const Scaffold(body: Text('Bulletin')),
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
    return (appContext: appContext, router: router);
  }

  String locationOf(GoRouter router) => router.state.uri.path;

  Future<void> closeEditSheet(WidgetTester tester) async {
    if (find.text('Edit title & details').evaluate().isEmpty) return;
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
  }

  Future<void> dirtyTitle(WidgetTester tester) async {
    await tester.tap(find.text('Edit title & details'));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, 'Title'), 'Edited gathering');
    await tester.pageBack();
    await tester.pumpAndSettle();
  }

  testWidgets('a guest sees the sign-in prompt and not the post',
      (tester) async {
    await pumpPost(tester);

    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Edit post'), findsOneWidget);
    expect(find.text(postTitle), findsNothing);
    expect(find.text('You cannot open this page'), findsNothing);
  });

  testWidgets('signing in as the author loads the edit page', (tester) async {
    final pumped = await pumpPost(tester);
    expect(find.text('Sign in to continue'), findsOneWidget);

    pumped.appContext.setCurrentUser(author);
    await tester.pumpAndSettle();

    expect(find.text('Sign in to continue'), findsNothing);
    expect(find.text(postTitle), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsOneWidget);
    expect(find.text('You cannot open this page'), findsNothing);
  });

  testWidgets('Home on a cold edit link opens the post', (tester) async {
    await pumpPost(tester);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text(postTitle), findsOneWidget);
    expect(find.text('Sign in to continue'), findsNothing);
  });

  testWidgets('the author stays on the edit page with Copy link',
      (tester) async {
    final pumped = await pumpPost(tester, user: author);
    await closeEditSheet(tester);

    expect(find.text(postTitle), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsOneWidget);
    expect(find.text('You cannot open this page'), findsNothing);
    expect(locationOf(pumped.router), '/post/$postId/edit');
  });

  testWidgets('a contributor stays on the edit page with Copy link',
      (tester) async {
    await pumpPost(
      tester,
      user: contributor,
      contributorUIDs: [contributor.id],
    );
    await closeEditSheet(tester);

    expect(find.text(postTitle), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsOneWidget);
    expect(find.text('You cannot open this page'), findsNothing);
  });

  testWidgets('a Leader who is not listed is denied after the post loads',
      (tester) async {
    await pumpPost(tester, user: leader);

    expect(find.text('You cannot open this page'), findsOneWidget);
    expect(
      find.text('Only the author or a contributor can edit this post.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Copy link'), findsNothing);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('a signed-in non-editor is denied after the post loads',
      (tester) async {
    await pumpPost(tester, user: member);

    expect(find.text('You cannot open this page'), findsOneWidget);
    expect(
      find.text('Only the author or a contributor can edit this post.'),
      findsOneWidget,
    );
    expect(find.byTooltip('Copy link'), findsNothing);
  });

  testWidgets('Copy link is hidden on the view page for a non-editor',
      (tester) async {
    await pumpPost(
      tester,
      user: member,
      location: '/post/$postId',
    );

    expect(find.text(postTitle), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsNothing);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('in-app Edit pushes the edit permalink', (tester) async {
    final pumped = await pumpPost(
      tester,
      user: author,
      location: '/post/$postId',
    );

    expect(locationOf(pumped.router), '/post/$postId');
    expect(find.byTooltip('Copy link'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(locationOf(pumped.router), '/post/$postId/edit');
    expect(find.text('Edit title & details'), findsOneWidget);
  });

  testWidgets('cancelling save stays on the edit URL', (tester) async {
    final pumped = await pumpPost(tester, user: author);
    await dirtyTitle(tester);

    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(find.text('Save changes'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(find.text('Save changes'), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Save'), findsOneWidget);
    expect(locationOf(pumped.router), '/post/$postId/edit');
  });

  testWidgets('a successful save on the edit URL returns to the post',
      (tester) async {
    ViewEventPage.debugCompleteSaveWithoutNetwork = true;
    final pumped = await pumpPost(tester, user: author);
    await dirtyTitle(tester);

    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();

    expect(locationOf(pumped.router), '/post/$postId');
    expect(find.text('Sunday Gathering'), findsNothing);
    expect(find.text('Edited gathering'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.byTooltip('Copy link'), findsOneWidget);
  });
}
