import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuthException;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../firebase/auth_manager.dart';
import '../firebase/db_managers/user_db_manager.dart';
import '../models/event/event_head.dart';
import '../models/user.dart';
import 'app_context.dart';
import 'app_links.dart';
import 'cache/directory_cache.dart';
import 'event_heads_repository.dart';
import 'placeholder_user_permissions.dart';
import 'user_schedule_service.dart';
import 'users_directory.dart';
import 'users_repository.dart';

/// One labelled slice of the opening load, in the order the bar can show them.
enum StartupLoadStep {
  opening,
  catalogs,
  posts,
  people,
  signingIn,
}

/// Determinate startup progress. [completed] climbs as each slice finishes.
typedef StartupProgressReporter = void Function({
  required int completed,
  required int total,
  required StartupLoadStep step,
});

/// Optional hook so tests can await soft-fail background revalidates.
///
/// Production passes a thunk into [unawaited]; tests may collect thunks and
/// run them later.
typedef StartupBackgroundScheduler = void Function(
  Future<void> Function() task,
);

/// Counts finished opening tasks and reports a determinate bar.
///
/// The cover names remaining work. Phase A slices start together, so among
/// those still running the label prefers catalogues, then the bulletin, then
/// people. Cold people often finish first; the cover then names catalogues or
/// the bulletin while those slices still hold the gate.
class StartupLoadProgress {
  StartupLoadProgress({
    required this.totalSteps,
    required StartupProgressReporter onProgress,
  }) : _onProgress = onProgress;

  final int totalSteps;
  final StartupProgressReporter _onProgress;

  int completedSteps = 0;
  final Set<StartupLoadStep> _unfinished = <StartupLoadStep>{};

  /// Bulletin data is three steps. Stored credentials add sign-in.
  static int totalFor({required bool willSignIn}) => willSignIn ? 4 : 3;

  /// Catalogues before the bulletin before people: that is the remaining-work
  /// order when several Phase A slices are still running.
  static const List<StartupLoadStep> _unfinishedLabelOrder = [
    StartupLoadStep.catalogs,
    StartupLoadStep.posts,
    StartupLoadStep.people,
    StartupLoadStep.signingIn,
  ];

  void startSteps(Iterable<StartupLoadStep> steps) {
    _unfinished.addAll(steps);
  }

  void report(StartupLoadStep step) {
    _onProgress(
      completed: completedSteps,
      total: totalSteps,
      step: step,
    );
  }

  void finishStep(StartupLoadStep step) {
    if (completedSteps < totalSteps) {
      completedSteps++;
    }
    _unfinished.remove(step);
    report(slowestUnfinished() ?? step);
  }

  /// Remaining slice to name on the cover, or null when nothing is in flight.
  StartupLoadStep? slowestUnfinished() {
    for (final step in _unfinishedLabelOrder) {
      if (_unfinished.contains(step)) return step;
    }
    return null;
  }
}

/// Loads churches/groups, the bulletin, and people together, then optional
/// sign-in. Each slice bumps the bar when it finishes; the label names work
/// that is still running. A failed slice still counts, and the shell opens
/// afterwards.
class EssentialStartupLoader {
  EssentialStartupLoader({
    required this.loadCatalogs,
    required this.loadPosts,
    required this.loadPeople,
    this.signIn,
  });

  final Future<void> Function() loadCatalogs;
  final Future<void> Function() loadPosts;
  final Future<void> Function() loadPeople;
  final Future<void> Function()? signIn;

  bool get willSignIn => signIn != null;

  /// Runs catalogues / posts / people together. When [signIn] is set, that
  /// work starts immediately so auth RTTs overlap Phase A; the progress step
  /// still finishes last. Call [onPhaseAComplete] after the three slices so
  /// sign-in can safely upgrade with painted heads/users.
  Future<void> run({
    required StartupProgressReporter onProgress,
    void Function()? onPhaseAComplete,
  }) async {
    final progress = StartupLoadProgress(
      totalSteps: StartupLoadProgress.totalFor(willSignIn: willSignIn),
      onProgress: onProgress,
    );
    progress.startSteps(const [
      StartupLoadStep.catalogs,
      StartupLoadStep.posts,
      StartupLoadStep.people,
    ]);
    progress.report(StartupLoadStep.opening);

    final signIn = this.signIn;
    final Future<void>? signInInflight = signIn == null
        ? null
        : () async {
            try {
              await signIn();
            } catch (e) {
              debugPrint(
                  'Startup step ${StartupLoadStep.signingIn} failed: $e');
            }
          }();

    await Future.wait([
      _finishAfter(loadCatalogs, StartupLoadStep.catalogs, progress),
      _finishAfter(loadPosts, StartupLoadStep.posts, progress),
      _finishAfter(loadPeople, StartupLoadStep.people, progress),
    ]);
    onPhaseAComplete?.call();

    if (signInInflight != null) {
      progress.startSteps(const [StartupLoadStep.signingIn]);
      progress.report(StartupLoadStep.signingIn);
      await signInInflight;
      progress.finishStep(StartupLoadStep.signingIn);
    }
  }

  Future<void> _finishAfter(
    Future<void> Function() task,
    StartupLoadStep step,
    StartupLoadProgress progress,
  ) async {
    try {
      await task();
    } catch (e) {
      debugPrint('Startup step $step failed: $e');
    } finally {
      progress.finishStep(step);
    }
  }
}

/// Directory passed into stored-credential upgrade.
///
/// Uses whatever Phase A painted. Cold people may still be empty; [currentUser]
/// from `fetchUserByAuthID` is always included. Does not wait for the
/// background people download or start another full `users` fetch.
List<User> usersForStoredCredentialUpgrade({
  required List<User> paintedUsers,
  required User currentUser,
}) {
  return directoryIncludingUser(users: paintedUsers, current: currentUser);
}

/// Writes a people paint into the startup list and [AppContext].
///
/// After a stored-credential upgrade the signed-in profile already has roles.
/// Keep that row so a later directory paint does not drop them.
/// A slim guest paint keeps any on-demand fills already in RAM.
void applyStartupPeopleDirectory({
  required AppContext app,
  required List<User> allUsers,
  required List<User> value,
  bool directoryComplete = true,
}) {
  final current = app.currentUser;
  var painted = !app.isCurrentUserGuest
      ? usersForStoredCredentialUpgrade(
          paintedUsers: value,
          currentUser: current,
        )
      : value;
  if (!directoryComplete) {
    painted = mergeDirectoryKeepingExtras(
      fetched: painted,
      existing: app.allUsers,
    );
  }
  allUsers
    ..clear()
    ..addAll(painted);
  app.setAllUsers(painted);
}

/// True when the opening route is the bulletin tab.
///
/// `/` uses [preferredStartupTab]. Record links such as `/post/:id` do not
/// need the bulletin window on the gate.
bool startupRouteNeedsBulletin({
  required String landingPath,
  required int preferredStartupTab,
}) {
  final path = landingPath.isEmpty ? '/' : landingPath;
  final uri = Uri(path: path.startsWith('/') ? path : '/$path');
  final redirected = AppLinks.redirectLocation(
        uri,
        preferredHomeTab: preferredStartupTab,
      ) ??
      uri.path;
  return AppLinks.homeTabIndexForPath(redirected) == AppLinks.bulletinTab;
}

/// Guest-first open: catalogues, posts, and people, then stored credentials.
///
/// Catalogues, posts, and people paint from Hive when a local snapshot exists,
/// then revalidate in the background without holding [StartupGate]. Cold /
/// empty Hive still awaits the network for catalogues. Cold posts await only
/// when the landing route is the bulletin tab (Q3-C); otherwise they use the
/// people deferral pattern. Cold people are deferred off the gate (priority 8)
/// so first open is not held by the full `users` fetch — directory still
/// lands in RAM via background apply. Stored-credential upgrade uses
/// `fetchUserByAuthID` and does not wait on that background people fetch
/// (Q3-B).
///
/// The app is already on screen. Call this from [StartupGate] so the bar can
/// follow [onProgress]. Failures stay on the guest session.
Future<void> loadEssentialAppData({
  required AppContext app,
  required SharedPreferences preferences,
  required AuthManager authManager,
  required String? email,
  required String? password,
  required StartupProgressReporter onProgress,
  EventHeadsRepository? eventHeadsRepository,
  UsersRepository? usersRepository,
  DirectoryCacheCoordinator? directories,
  StartupBackgroundScheduler? scheduleBackground,
  String landingPath = '/',
  int preferredStartupTab = 1,
}) {
  final headsRepository = eventHeadsRepository ?? EventHeadsRepository();
  final peopleRepository = usersRepository ?? UsersRepository();
  final directoryCache = directories ?? DirectoryCacheCoordinator.instance;
  final runBackground = scheduleBackground ??
      ((Future<void> Function() task) => unawaited(task()));

  final List<EventHead> heads = <EventHead>[];
  final List<User> allUsers = <User>[];
  final bool willSignIn =
      email != null && email != '' && password != null && password != '';
  final bool deferColdPosts = !startupRouteNeedsBulletin(
    landingPath: landingPath,
    preferredStartupTab: preferredStartupTab,
  );
  final phaseASettled = Completer<void>();

  return EssentialStartupLoader(
    loadCatalogs: () => _loadCatalogsPaintFirst(
      app: app,
      directories: directoryCache,
      runBackground: runBackground,
    ),
    loadPosts: () => loadStartupPostsPaintFirst(
      app: app,
      heads: heads,
      headsRepository: headsRepository,
      runBackground: runBackground,
      deferColdRemote: deferColdPosts,
    ),
    loadPeople: () => _loadPeoplePaintFirst(
      app: app,
      preferences: preferences,
      allUsers: allUsers,
      peopleRepository: peopleRepository,
      runBackground: runBackground,
      fullDirectory: willSignIn,
    ),
    signIn: willSignIn
        ? () => _signInFromStoredCredentials(
              app: app,
              authManager: authManager,
              email: email,
              password: password,
              heads: heads,
              headsRepository: headsRepository,
              directories: directoryCache,
              phaseASettled: phaseASettled.future,
              deferColdPosts: deferColdPosts,
            )
        : null,
  ).run(
    onProgress: onProgress,
    onPhaseAComplete: () {
      if (!phaseASettled.isCompleted) {
        phaseASettled.complete();
      }
    },
  );
}

/// Hydrate Hive catalogues; when anything painted, revalidate in the
/// background. Cold / empty Hive awaits [revalidate] so the shell does not
/// open with an empty directory of ministries / locations / groups.
Future<void> loadCatalogsPaintFirst({
  required Future<bool> Function() hydrate,
  required Future<void> Function() revalidate,
  required StartupBackgroundScheduler scheduleBackground,
}) async {
  final painted = await hydrate();
  if (painted) {
    scheduleBackground(() async {
      try {
        await revalidate();
      } catch (e) {
        debugPrint('Startup catalogs background revalidate failed: $e');
      }
    });
    return;
  }
  await revalidate();
}

Future<void> _loadCatalogsPaintFirst({
  required AppContext app,
  required DirectoryCacheCoordinator directories,
  required StartupBackgroundScheduler runBackground,
}) async {
  directories.attach(app);
  await loadCatalogsPaintFirst(
    hydrate: () => directories.hydrateCatalogs(app),
    revalidate: () => directories.revalidate(app: app, ignoreCooldown: true),
    scheduleBackground: runBackground,
  );
}

/// Paint [local] when non-empty and soft-fail revalidate in the background.
///
/// Empty [local] awaits [fetchRemote] by default so cold open does not flash
/// empty data. Pass [deferColdRemote] for people (priority 8) and for cold
/// posts unless the landing route is the bulletin (Q3-C): finish the startup
/// step immediately and apply the remote result in the background.
Future<void> loadPaintFirstSlice<T>({
  required List<T> local,
  required Future<List<T>> Function() fetchRemote,
  required void Function(List<T> value) apply,
  required StartupBackgroundScheduler scheduleBackground,
  String debugLabel = 'startup',
  bool deferColdRemote = false,
}) async {
  if (local.isEmpty) {
    if (deferColdRemote) {
      scheduleBackground(() async {
        try {
          apply(await fetchRemote());
        } catch (e) {
          debugPrint('$debugLabel background revalidate failed: $e');
        }
      });
      return;
    }
    apply(await fetchRemote());
    return;
  }

  apply(local);
  scheduleBackground(() async {
    try {
      apply(await fetchRemote());
    } catch (e) {
      debugPrint('$debugLabel background revalidate failed: $e');
    }
  });
}

/// Paint-first bulletin window for startup.
///
/// Empty Hive awaits [EventHeadsRepository.fetchEventHeads] unless
/// [deferColdRemote] is true (cold posts off a non-bulletin landing).
Future<void> loadStartupPostsPaintFirst({
  required AppContext app,
  required List<EventHead> heads,
  required EventHeadsRepository headsRepository,
  required StartupBackgroundScheduler runBackground,
  required bool deferColdRemote,
}) async {
  final local = await headsRepository.readCachedEventHeadsIfPresent();
  final defer = local.isEmpty && deferColdRemote;
  try {
    await loadPaintFirstSlice<EventHead>(
      local: local,
      fetchRemote: headsRepository.fetchEventHeads,
      apply: (value) {
        heads
          ..clear()
          ..addAll(value);
        app.setAllEventHeads(value);
        debugPrint('Successfully loaded ${value.length} posts for guest user');
      },
      scheduleBackground: (task) {
        runBackground(() async {
          try {
            await task();
          } finally {
            app.markEventHeadsSettled();
          }
        });
      },
      deferColdRemote: defer,
      debugLabel: 'Startup posts',
    );
  } finally {
    if (!defer) {
      app.markEventHeadsSettled();
    }
  }
}

Future<void> _loadPeoplePaintFirst({
  required AppContext app,
  required SharedPreferences preferences,
  required List<User> allUsers,
  required UsersRepository peopleRepository,
  required StartupBackgroundScheduler runBackground,
  required bool fullDirectory,
}) async {
  final local = await peopleRepository.readCachedUsersIfPresent();
  var directoryComplete = local.isEmpty
      ? fullDirectory
      : await peopleRepository.readCachedUsersDirectoryComplete();
  await loadPaintFirstSlice<User>(
    local: local,
    fetchRemote: () async {
      final result = await peopleRepository.fetchUsersWithMeta(
        fullDirectory: fullDirectory,
      );
      directoryComplete = result.directoryComplete;
      if (!result.fromCache) {
        await preferences.setBool('fetchUserImages', true);
      }
      return result.users;
    },
    apply: (value) {
      applyStartupPeopleDirectory(
        app: app,
        allUsers: allUsers,
        value: value,
        directoryComplete: directoryComplete,
      );
    },
    scheduleBackground: runBackground,
    deferColdRemote: true,
    debugLabel: 'Startup people',
  );
}

Future<void> _signInFromStoredCredentials({
  required AppContext app,
  required AuthManager authManager,
  required String email,
  required String password,
  required List<EventHead> heads,
  required EventHeadsRepository headsRepository,
  required DirectoryCacheCoordinator directories,
  required Future<void> phaseASettled,
  required bool deferColdPosts,
}) async {
  debugPrint('Found stored credentials, attempting background login...');
  try {
    final authID = await authManager.loginAndReturnAuthID(email, password);
    final userDBManager = UserDBManager();
    final currentUser = await userDBManager.fetchUserByAuthID(authID);
    if (currentUser == null || !canSignInWithVolunteerProfile(currentUser)) {
      return;
    }

    currentUser.setRoles(await userDBManager.fetchUserRoles(currentUser.id));

    // Auth RTTs overlap Phase A; wait for painted heads before upgrade.
    // People may still be filling in the background.
    await phaseASettled;

    var loadedHeads = List<EventHead>.from(
      app.eventHeads.isNotEmpty ? app.eventHeads : heads,
    );
    if (loadedHeads.isEmpty && !deferColdPosts) {
      loadedHeads = await headsRepository.fetchEventHeads();
    }
    final scheduleService = UserScheduleService(userDBManager: userDBManager);
    await scheduleService.pruneStaleRoles(
      user: currentUser,
      eventHeads: loadedHeads,
    );
    if (app.eventHeads.isNotEmpty) {
      loadedHeads = List<EventHead>.from(app.eventHeads);
    }

    // Cold people may still be landing in the background (priority 8 / Q3-B).
    // Upgrade with fetchUserByAuthID; do not wait for the people download or
    // start a second full users fetch. Snapshot RAM after the last await so a
    // directory paint that already landed is not wiped. Brief missing faces
    // are OK until that background apply finishes.
    final loadedUsers = usersForStoredCredentialUpgrade(
      paintedUsers: app.allUsers,
      currentUser: currentUser,
    );

    app.upgradeToAuthenticatedUser(
      user: currentUser,
      heads: loadedHeads,
      allUsers: loadedUsers,
    );
    await directories.seedFromLocalIfSignedIn();
    debugPrint(
        'Successfully upgraded guest to authenticated user: ${currentUser.forname}');
  } on FirebaseAuthException catch (e) {
    debugPrint('Background login failed: $e');
  }
}
