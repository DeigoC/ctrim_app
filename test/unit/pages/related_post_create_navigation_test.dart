import 'package:ctrim_app/models/event/event_metadata.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/app_links.dart';
import 'package:ctrim_app/utility/related_post_create_return.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  setUp(() {
    GoRouter.optionURLReflectsImperativeAPIs = true;
  });

  testWidgets(
      'saving a related post with context.go does not refresh a disposed parent',
      (tester) async {
    final parentMeta = EventMetadata(authorUID: 'ada');
    final cachedMeta = EventMetadata(authorUID: 'ada');
    Object? flutterError;

    final oldOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      flutterError = details.exception;
      oldOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = oldOnError);

    final router = GoRouter(
      initialLocation: '/post/parent',
      routes: [
        GoRoute(
          path: '/post/:id',
          builder: (context, state) {
            final id = state.pathParameters['id']!;
            if (id == 'parent') {
              return _ParentHost(
                metadata: parentMeta,
                cached: cachedMeta,
              );
            }
            return Scaffold(body: Text('Opened $id'));
          },
        ),
        GoRoute(
          path: '/posts/new',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () {
                cachedMeta.childrenPostIDs.add('child-1');
                AppLinks.openCreatedPost(context, 'child-1');
              },
              child: const Text('Save related'),
            ),
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add related'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save related'));
    await tester.pumpAndSettle();

    expect(flutterError, isNull);
    expect(find.text('Opened child-1'), findsOneWidget);
    expect(find.text('Pick template'), findsNothing);
    expect(find.text('Parent open'), findsNothing);
  });

  testWidgets(
      'cancelling related create keeps the parent and merges ChildrenIDs',
      (tester) async {
    final parentMeta = EventMetadata(authorUID: 'ada');
    final cachedMeta = EventMetadata(authorUID: 'ada')
      ..childrenPostIDs.add('child-1');

    final router = GoRouter(
      initialLocation: '/post/parent',
      routes: [
        GoRoute(
          path: '/post/:id',
          builder: (_, __) => _ParentHost(
            metadata: parentMeta,
            cached: cachedMeta,
          ),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add related'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel picker'));
    await tester.pumpAndSettle();

    expect(find.text('Parent open'), findsOneWidget);
    expect(parentMeta.childrenPostIDs, ['child-1']);
    expect(find.text('children:child-1'), findsOneWidget);
  });

  testWidgets('saving from the template picker opens the new post',
      (tester) async {
    final router = GoRouter(
      initialLocation: '/bulletin',
      routes: [
        GoRoute(
          path: '/bulletin',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (pickerContext) => Scaffold(
                      body: TextButton(
                        onPressed: () {
                          pickerContext.push('/posts/new?template=sunday');
                        },
                        child: const Text('Pick template'),
                      ),
                    ),
                  ),
                );
              },
              child: const Text('Add Post'),
            ),
          ),
        ),
        GoRoute(
          path: '/posts/new',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => AppLinks.openCreatedPost(context, 'new-1'),
              child: const Text('Save post'),
            ),
          ),
        ),
        GoRoute(
          path: '/post/:id',
          builder: (_, state) =>
              Scaffold(body: Text('Opened ${state.pathParameters['id']}')),
        ),
      ],
    );

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add Post'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save post'));
    await tester.pumpAndSettle();

    expect(find.text('Opened new-1'), findsOneWidget);
    expect(find.text('Pick template'), findsNothing);
  });
}

class _ParentHost extends StatefulWidget {
  const _ParentHost({
    required this.metadata,
    required this.cached,
  });

  final EventMetadata metadata;
  final EventMetadata cached;

  @override
  State<_ParentHost> createState() => _ParentHostState();
}

class _ParentHostState extends State<_ParentHost> {
  Future<void> _onAddPost() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (pickerContext) => Scaffold(
          body: Column(
            children: [
              TextButton(
                onPressed: () {
                  pickerContext
                      .push('/posts/new?template=sunday&parent=parent');
                },
                child: const Text('Pick template'),
              ),
              TextButton(
                onPressed: () => Navigator.of(pickerContext).pop(),
                child: const Text('Cancel picker'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (!RelatedPostCreateReturn.syncChildrenIfMounted(
      mounted: mounted,
      page: widget.metadata,
      cached: widget.cached,
    )) {
      return;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          const Text('Parent open'),
          Text('children:${widget.metadata.childrenPostIDs.join(',')}'),
          TextButton(
            onPressed: _onAddPost,
            child: const Text('Add related'),
          ),
        ],
      ),
    );
  }
}
