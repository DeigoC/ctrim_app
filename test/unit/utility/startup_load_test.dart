import 'dart:async';

import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/models/user_role_assignment.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/event_heads_repository.dart';
import 'package:ctrim_app/utility/startup_load.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _Report = ({
  int completed,
  int total,
  StartupLoadStep step,
});

void main() {
  group('EssentialStartupLoader', () {
    test('advances as each parallel step finishes', () async {
      final catalogs = Completer<void>();
      final posts = Completer<void>();
      final people = Completer<void>();
      final reports = <_Report>[];

      final done = EssentialStartupLoader(
        loadCatalogs: () => catalogs.future,
        loadPosts: () => posts.future,
        loadPeople: () => people.future,
      ).run(onProgress: ({
        required int completed,
        required int total,
        required StartupLoadStep step,
      }) {
        reports.add((completed: completed, total: total, step: step));
      });

      await pumpEventQueue();
      expect(reports, [
        (completed: 0, total: 3, step: StartupLoadStep.opening),
      ]);

      people.complete();
      await pumpEventQueue();
      expect(reports.last, (
        completed: 1,
        total: 3,
        step: StartupLoadStep.catalogs,
      ));

      catalogs.complete();
      await pumpEventQueue();
      expect(reports.last.step, StartupLoadStep.posts);
      expect(reports.last.completed, 2);

      posts.complete();
      await done;
      expect(reports.last, (
        completed: 3,
        total: 3,
        step: StartupLoadStep.posts,
      ));
    });

    test('names remaining work when people finishes first', () async {
      final catalogs = Completer<void>();
      final posts = Completer<void>();
      final people = Completer<void>();
      final reports = <_Report>[];

      final done = EssentialStartupLoader(
        loadCatalogs: () => catalogs.future,
        loadPosts: () => posts.future,
        loadPeople: () => people.future,
      ).run(onProgress: ({
        required int completed,
        required int total,
        required StartupLoadStep step,
      }) {
        reports.add((completed: completed, total: total, step: step));
      });

      people.complete();
      await pumpEventQueue();
      expect(
        reports.map((report) => report.step),
        isNot(contains(StartupLoadStep.people)),
      );
      expect(reports.last.step, StartupLoadStep.catalogs);

      catalogs.complete();
      posts.complete();
      await done;
    });

    test('names people when that slice is the last one still running',
        () async {
      final catalogs = Completer<void>();
      final posts = Completer<void>();
      final people = Completer<void>();
      final reports = <_Report>[];

      final done = EssentialStartupLoader(
        loadCatalogs: () => catalogs.future,
        loadPosts: () => posts.future,
        loadPeople: () => people.future,
      ).run(onProgress: ({
        required int completed,
        required int total,
        required StartupLoadStep step,
      }) {
        reports.add((completed: completed, total: total, step: step));
      });

      catalogs.complete();
      posts.complete();
      await pumpEventQueue();
      expect(reports.last, (
        completed: 2,
        total: 3,
        step: StartupLoadStep.people,
      ));

      people.complete();
      await done;
    });

    test('a failed step still fills the bar and the load finishes', () async {
      final reports = <_Report>[];

      await EssentialStartupLoader(
        loadCatalogs: () async {},
        loadPosts: () async {
          throw StateError('offline');
        },
        loadPeople: () async {},
      ).run(onProgress: ({
        required int completed,
        required int total,
        required StartupLoadStep step,
      }) {
        reports.add((completed: completed, total: total, step: step));
      });

      expect(reports.first.step, StartupLoadStep.opening);
      expect(reports.last.completed, 3);
      expect(reports.last.total, 3);
      expect(
        reports.map((report) => report.completed),
        containsAll([1, 2, 3]),
      );
    });

    test('sign-in overlaps Phase A and finishes last on the progress bar',
        () async {
      final catalogs = Completer<void>();
      final posts = Completer<void>();
      final people = Completer<void>();
      final signIn = Completer<void>();
      final reports = <_Report>[];
      var signInStarted = false;
      var phaseACompleteCalls = 0;

      final done = EssentialStartupLoader(
        loadCatalogs: () => catalogs.future,
        loadPosts: () => posts.future,
        loadPeople: () => people.future,
        signIn: () {
          signInStarted = true;
          return signIn.future;
        },
      ).run(
        onProgress: ({
          required int completed,
          required int total,
          required StartupLoadStep step,
        }) {
          reports.add((completed: completed, total: total, step: step));
        },
        onPhaseAComplete: () => phaseACompleteCalls++,
      );

      await pumpEventQueue();
      expect(reports.single.total, 4);
      expect(signInStarted, isTrue);
      expect(phaseACompleteCalls, 0);

      catalogs.complete();
      posts.complete();
      people.complete();
      await pumpEventQueue();

      expect(phaseACompleteCalls, 1);
      expect(reports.last, (
        completed: 3,
        total: 4,
        step: StartupLoadStep.signingIn,
      ));

      signIn.complete();
      await done;
      expect(reports.last, (
        completed: 4,
        total: 4,
        step: StartupLoadStep.signingIn,
      ));
    });
  });

  group('usersForStoredCredentialUpgrade', () {
    User user(String id, {String forname = 'Ann'}) {
      return User(id: id, forname: forname, surname: 'Bee');
    }

    test('cold empty directory upgrades with the signed-in profile only', () {
      final current = user('u1', forname: 'Cara');
      expect(
        usersForStoredCredentialUpgrade(
          paintedUsers: const [],
          currentUser: current,
        ),
        [current],
      );
    });

    test('replaces a painted row with the signed-in profile', () {
      final painted = user('u1', forname: 'Old');
      final other = user('u2', forname: 'Pat');
      final current = user('u1', forname: 'Cara');
      expect(
        usersForStoredCredentialUpgrade(
          paintedUsers: [painted, other],
          currentUser: current,
        ),
        [other, current],
      );
    });
  });

  group('loadStartupPostsPaintFirst', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    AppContext context() {
      return AppContext(
        prefInstance: prefs,
        cacheDir: null,
        appDir: null,
      );
    }

    test('defers a cold window when the landing route does not need it',
        () async {
      final app = context();
      final remote = Completer<List<EventHead>>();
      final headsRepository = _FakeEventHeadsRepository(remote: remote);
      final heads = <EventHead>[];
      final background = <Future<void> Function()>[];
      final deferColdRemote = !startupRouteNeedsBulletin(
        landingPath: '/ctrim',
        preferredStartupTab: 1,
      );

      await loadStartupPostsPaintFirst(
        app: app,
        heads: heads,
        headsRepository: headsRepository,
        runBackground: background.add,
        deferColdRemote: deferColdRemote,
      );

      expect(deferColdRemote, isTrue);
      expect(headsRepository.fetchCalls, 0);
      expect(app.eventHeadsSettled, isFalse);
      expect(background, hasLength(1));

      final pending = background.single();
      await pumpEventQueue();
      expect(headsRepository.fetchCalls, 1);
      expect(app.eventHeadsSettled, isFalse);

      remote.complete([EventHead(id: 'p1', title: 'Sunday')]);
      await pending;
      expect(app.eventHeads.map((head) => head.id), ['p1']);
      expect(app.eventHeadsSettled, isTrue);
    });

    test('awaits a cold window when the landing route is the bulletin',
        () async {
      final app = context();
      final remote = Completer<List<EventHead>>();
      final headsRepository = _FakeEventHeadsRepository(remote: remote);
      final heads = <EventHead>[];
      var finished = false;
      final deferColdRemote = !startupRouteNeedsBulletin(
        landingPath: '/bulletin',
        preferredStartupTab: 1,
      );

      final done = loadStartupPostsPaintFirst(
        app: app,
        heads: heads,
        headsRepository: headsRepository,
        runBackground: (_) {},
        deferColdRemote: deferColdRemote,
      ).then((_) => finished = true);

      await pumpEventQueue();
      expect(deferColdRemote, isFalse);
      expect(finished, isFalse);
      expect(headsRepository.fetchCalls, 1);
      expect(app.eventHeadsSettled, isFalse);

      remote.complete([EventHead(id: 'p1', title: 'Sunday')]);
      await done;
      expect(finished, isTrue);
      expect(app.eventHeads.map((head) => head.id), ['p1']);
      expect(app.eventHeadsSettled, isTrue);
    });
  });

  group('startupRouteNeedsBulletin', () {
    test('bulletin tab and / with bulletin startup need the window', () {
      expect(
        startupRouteNeedsBulletin(
          landingPath: '/bulletin',
          preferredStartupTab: 1,
        ),
        isTrue,
      );
      expect(
        startupRouteNeedsBulletin(
          landingPath: '/',
          preferredStartupTab: 0,
        ),
        isTrue,
      );
    });

    test('CTRIM, permalinks, and default / do not hold for posts', () {
      expect(
        startupRouteNeedsBulletin(
          landingPath: '/',
          preferredStartupTab: 1,
        ),
        isFalse,
      );
      expect(
        startupRouteNeedsBulletin(
          landingPath: '/ctrim',
          preferredStartupTab: 0,
        ),
        isFalse,
      );
      expect(
        startupRouteNeedsBulletin(
          landingPath: '/post/post-42',
          preferredStartupTab: 0,
        ),
        isFalse,
      );
    });
  });

  group('applyStartupPeopleDirectory', () {
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    });

    AppContext context({User? user}) {
      return AppContext(
        prefInstance: prefs,
        cacheDir: null,
        appDir: null,
        user: user,
      );
    }

    test('guest paint writes the directory as fetched', () {
      final app = context();
      final allUsers = <User>[];
      final fetched = [
        User(id: 'u2', forname: 'Pat', surname: 'Bee'),
      ];

      applyStartupPeopleDirectory(
        app: app,
        allUsers: allUsers,
        value: fetched,
      );

      expect(app.allUsers.map((user) => user.id), ['u2']);
      expect(allUsers.map((user) => user.id), ['u2']);
    });

    test('slim guest paint keeps on-demand fills already in RAM', () {
      final filled = User(
        id: 'p1',
        forname: 'Pat',
        surname: 'Kay',
        isPlaceholder: true,
      );
      final app = context()..addOrUpdateUser(filled);
      final allUsers = <User>[filled];
      final fetched = [
        User(id: 'u2', forname: 'Ada', surname: 'Bee', authID: 'auth-2'),
      ];

      applyStartupPeopleDirectory(
        app: app,
        allUsers: allUsers,
        value: fetched,
        directoryComplete: false,
      );

      expect(app.userById('u2')?.forname, 'Ada');
      expect(app.userById('p1'), same(filled));
      expect(allUsers.map((user) => user.id), containsAll(['u2', 'p1']));
    });

    test('signed-in paint keeps the current profile and its roles', () {
      final current = User(id: 'u1', forname: 'Cara', surname: 'Bee')
        ..setRoles([
          UserRoleAssignment(
            postID: 'p1',
            roleID: 1,
            start: DateTime(2026, 12, 23, 10),
            end: DateTime(2026, 12, 23, 11),
            title: 'Welcome',
          ),
        ]);
      final app = context(user: current);
      final allUsers = <User>[current];
      final fetched = [
        User(id: 'u1', forname: 'Cara', surname: 'Bee'),
        User(id: 'u2', forname: 'Pat', surname: 'Bee'),
      ];

      applyStartupPeopleDirectory(
        app: app,
        allUsers: allUsers,
        value: fetched,
      );

      expect(app.userById('u1'), same(current));
      expect(app.userById('u1')!.roles, hasLength(1));
      expect(app.userById('u2')?.forname, 'Pat');
      expect(allUsers.map((user) => user.id), containsAll(['u1', 'u2']));
    });
  });

  group('loadPaintFirstSlice', () {
    test('paints local then finishes before remote returns', () async {
      final remote = Completer<List<String>>();
      final applied = <List<String>>[];
      final background = <Future<void> Function()>[];
      var remoteCalls = 0;

      await loadPaintFirstSlice<String>(
        local: const ['local'],
        fetchRemote: () async {
          remoteCalls++;
          return remote.future;
        },
        apply: applied.add,
        scheduleBackground: background.add,
      );

      expect(applied, [
        ['local'],
      ]);
      expect(remoteCalls, 0);
      expect(background, hasLength(1));

      final pending = background.single();
      remote.complete(const ['remote']);
      await pending;

      expect(remoteCalls, 1);
      expect(applied, [
        ['local'],
        ['remote'],
      ]);
    });

    test('empty local awaits remote before returning', () async {
      final remote = Completer<List<String>>();
      final applied = <List<String>>[];
      final background = <Future<void> Function()>[];
      var finished = false;

      final done = loadPaintFirstSlice<String>(
        local: const [],
        fetchRemote: () => remote.future,
        apply: applied.add,
        scheduleBackground: background.add,
      ).then((_) => finished = true);

      await pumpEventQueue();
      expect(finished, isFalse);
      expect(applied, isEmpty);
      expect(background, isEmpty);

      remote.complete(const ['remote']);
      await done;

      expect(finished, isTrue);
      expect(applied, [
        ['remote'],
      ]);
    });

    test('deferColdRemote finishes before remote returns', () async {
      final remote = Completer<List<String>>();
      final applied = <List<String>>[];
      final background = <Future<void> Function()>[];
      var remoteCalls = 0;

      await loadPaintFirstSlice<String>(
        local: const [],
        fetchRemote: () async {
          remoteCalls++;
          return remote.future;
        },
        apply: applied.add,
        scheduleBackground: background.add,
        deferColdRemote: true,
      );

      expect(applied, isEmpty);
      expect(remoteCalls, 0);
      expect(background, hasLength(1));

      final pending = background.single();
      remote.complete(const ['remote']);
      await pending;

      expect(remoteCalls, 1);
      expect(applied, [
        ['remote'],
      ]);
    });

    test('deferColdRemote soft-fails and leaves apply empty', () async {
      final applied = <List<String>>[];
      final background = <Future<void> Function()>[];

      await loadPaintFirstSlice<String>(
        local: const [],
        fetchRemote: () async => throw StateError('offline'),
        apply: applied.add,
        scheduleBackground: background.add,
        deferColdRemote: true,
      );
      await background.single();

      expect(applied, isEmpty);
    });

    test('background failure keeps the local paint', () async {
      final applied = <List<String>>[];
      final background = <Future<void> Function()>[];

      await loadPaintFirstSlice<String>(
        local: const ['local'],
        fetchRemote: () async => throw StateError('offline'),
        apply: applied.add,
        scheduleBackground: background.add,
      );
      await background.single();

      expect(applied, [
        ['local'],
      ]);
    });
  });

  group('loadCatalogsPaintFirst', () {
    test('hydrated catalogs finish before revalidate returns', () async {
      final revalidate = Completer<void>();
      final background = <Future<void> Function()>[];
      var hydrateCalls = 0;
      var revalidateCalls = 0;

      await loadCatalogsPaintFirst(
        hydrate: () async {
          hydrateCalls++;
          return true;
        },
        revalidate: () async {
          revalidateCalls++;
          return revalidate.future;
        },
        scheduleBackground: background.add,
      );

      expect(hydrateCalls, 1);
      expect(revalidateCalls, 0);
      expect(background, hasLength(1));

      final pending = background.single();
      revalidate.complete();
      await pending;

      expect(revalidateCalls, 1);
    });

    test('cold catalogs await revalidate', () async {
      final revalidate = Completer<void>();
      final background = <Future<void> Function()>[];
      var finished = false;

      final done = loadCatalogsPaintFirst(
        hydrate: () async => false,
        revalidate: () => revalidate.future,
        scheduleBackground: background.add,
      ).then((_) => finished = true);

      await pumpEventQueue();
      expect(finished, isFalse);
      expect(background, isEmpty);

      revalidate.complete();
      await done;

      expect(finished, isTrue);
    });

    test('background revalidate failure does not throw', () async {
      final background = <Future<void> Function()>[];

      await loadCatalogsPaintFirst(
        hydrate: () async => true,
        revalidate: () async => throw StateError('offline'),
        scheduleBackground: background.add,
      );
      await background.single();
    });
  });
}

class _FakeEventHeadsRepository extends EventHeadsRepository {
  _FakeEventHeadsRepository({required this.remote});

  final Completer<List<EventHead>> remote;
  int fetchCalls = 0;

  @override
  Future<List<EventHead>> readCachedEventHeadsIfPresent() async => const [];

  @override
  Future<List<EventHead>> fetchEventHeads({bool forceRefresh = false}) {
    fetchCalls++;
    return remote.future;
  }
}
