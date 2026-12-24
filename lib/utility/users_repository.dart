import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../firebase/db_managers/id_tracker.dart';
import '../firebase/db_managers/user_db_manager.dart';
import '../models/user.dart';
import 'app_context.dart';
import 'cache/collection_cache_policy.dart';
import 'cache/hive_cache_io.dart';
import 'cache/local_data_manager.dart';
import 'cache/persist_users_local_cache.dart';
import 'cache/users_local_cache.dart';
import 'inflight_share.dart';
import 'users_directory.dart';

class UsersLoadResult {
  const UsersLoadResult({
    required this.users,
    required this.fromCache,
    this.directoryComplete = true,
  });

  final List<User> users;
  final bool fromCache;

  /// False when this snapshot is the guest slim directory (no placeholders).
  final bool directoryComplete;
}

/// Loads volunteer profiles from Hive when `id_tracker/users.lastUpdate` matches.
class UsersRepository {
  UsersRepository({
    LocalDataManager? localDataManager,
    UserDBManager? userDBManager,
    IDTrackerDBManager? idTracker,
  })  : _localDataManager = localDataManager ?? LocalDataManager(),
        _userDBManager = userDBManager ?? UserDBManager(),
        _idTracker = idTracker ?? IDTrackerDBManager();

  final LocalDataManager _localDataManager;
  final UserDBManager _userDBManager;
  final IDTrackerDBManager _idTracker;

  /// Shared across [UsersRepository] instances so startup, Who's Who, and
  /// registration do not start a second full `users` download.
  static final InflightShare<UsersLoadResult> _fullFetchInflight =
      InflightShare<UsersLoadResult>();

  /// Guest slim query. Kept separate so a slim fetch cannot satisfy a full one.
  static final InflightShare<UsersLoadResult> _slimFetchInflight =
      InflightShare<UsersLoadResult>();

  @visibleForTesting
  static void resetFetchInflight() {
    _fullFetchInflight.reset();
    _slimFetchInflight.reset();
  }

  Future<List<User>> fetchUsers({
    bool forceRefresh = false,
    bool fullDirectory = true,
  }) async {
    final result = await fetchUsersWithMeta(
      forceRefresh: forceRefresh,
      fullDirectory: fullDirectory,
    );
    return result.users;
  }

  /// Hive snapshot for paint-first startup. Empty when there is nothing to paint.
  Future<List<User>> readCachedUsersIfPresent() async {
    final cached = await _readCachedUsers();
    return cached.users;
  }

  /// Missing Hive flag means a legacy full cache.
  Future<bool> readCachedUsersDirectoryComplete() async {
    try {
      return await _localDataManager.readUsersDirectoryComplete();
    } catch (e) {
      debugPrint('UsersRepository: directory completeness read failed: $e');
      return false;
    }
  }

  Future<UsersLoadResult> fetchUsersWithMeta({
    bool forceRefresh = false,
    bool fullDirectory = true,
  }) {
    if (fullDirectory) {
      return _fullFetchInflight.share(
        forceRefresh: forceRefresh,
        start: () => _fetchUsersWithMetaBody(
          forceRefresh: forceRefresh,
          fullDirectory: true,
        ),
      );
    }
    return _slimFetchInflight.share(
      forceRefresh: forceRefresh,
      start: () => _fetchUsersWithMetaBody(
        forceRefresh: forceRefresh,
        fullDirectory: false,
      ),
    );
  }

  /// Batch-get [ids] that are missing from [app] and keep them in RAM only.
  Future<void> fillMissingUsers({
    required AppContext app,
    required Iterable<String> ids,
  }) async {
    final missing = missingDirectoryUserIds(ids: ids, userById: app.userById);
    if (missing.isEmpty) return;
    try {
      final fetched = await _userDBManager.fetchUsersByIds(missing);
      for (final user in fetched) {
        if (app.userById(user.id) == null) {
          app.addOrUpdateUser(user);
        }
      }
    } catch (e) {
      debugPrint('UsersRepository: missing user fill failed: $e');
    }
  }

  Future<UsersLoadResult> _fetchUsersWithMetaBody({
    bool forceRefresh = false,
    required bool fullDirectory,
  }) async {
    final packageInfo = await PackageInfo.fromPlatform();
    final currentVersion = packageInfo.version;
    final cached = await _readCachedUsers();
    final cacheComplete = await readCachedUsersDirectoryComplete();

    int remoteLastUpdate;
    try {
      remoteLastUpdate =
          await _idTracker.fetchLastUpdate(IDTrackerDBManager.usersDoc);
    } catch (e) {
      debugPrint(
          'UsersRepository: lastUpdate read failed, using cache if any: $e');
      if (cached.users.isNotEmpty &&
          cacheSatisfiesDirectoryRequest(
            fullDirectory: fullDirectory,
            cacheComplete: cacheComplete,
          )) {
        return UsersLoadResult(
          users: cached.users,
          fromCache: true,
          directoryComplete: cacheComplete,
        );
      }
      rethrow;
    }

    var localLastUpdate = 0;
    try {
      localLastUpdate =
          await _localDataManager.readCollectionLastUpdate('users');
    } catch (e) {
      debugPrint('UsersRepository: local lastUpdate read failed: $e');
    }
    if (shouldUseLocalCollectionCache(
          forceRefresh: forceRefresh,
          hasCachedRecords: cached.users.isNotEmpty,
          remoteLastUpdate: remoteLastUpdate,
          localLastUpdate: localLastUpdate,
          cachedAppVersion: cached.appVersion,
          currentAppVersion: currentVersion,
        ) &&
        cacheSatisfiesDirectoryRequest(
          fullDirectory: fullDirectory,
          cacheComplete: cacheComplete,
        )) {
      debugPrint('--fetching users from Local Data (${cached.users.length})');
      return UsersLoadResult(
        users: cached.users,
        fromCache: true,
        directoryComplete: cacheComplete,
      );
    }

    debugPrint(fullDirectory
        ? '--fetching users from DB'
        : '--fetching guest users from DB');
    try {
      final fetched = fullDirectory
          ? await _userDBManager.fetchAllUsers()
          : await _userDBManager.fetchGuestDirectoryUsers();
      final allUsers = fullDirectory
          ? fetched
          : fetched.where(guestDirectoryIncludes).toList();
      var lastUpdate = remoteLastUpdate;
      if (lastUpdate <= 0) {
        lastUpdate =
            await _idTracker.tryTouchLastUpdate(IDTrackerDBManager.usersDoc);
        if (lastUpdate <= 0) {
          lastUpdate = DateTime.now().millisecondsSinceEpoch;
        }
      }
      await HiveCacheIo.writeBestEffort(
        () => persistUsersLocalCache(
          allUsers,
          lastUpdate: lastUpdate,
          directoryComplete: fullDirectory,
          localDataManager: _localDataManager,
        ),
        label: 'UsersRepository: local cache write failed',
      );
      return UsersLoadResult(
        users: allUsers,
        fromCache: false,
        directoryComplete: fullDirectory,
      );
    } catch (e) {
      debugPrint('UsersRepository: remote fetch failed: $e');
      if (cached.users.isNotEmpty &&
          cacheSatisfiesDirectoryRequest(
            fullDirectory: fullDirectory,
            cacheComplete: cacheComplete,
          )) {
        return UsersLoadResult(
          users: cached.users,
          fromCache: true,
          directoryComplete: cacheComplete,
        );
      }
      rethrow;
    }
  }

  Future<({List<User> users, String appVersion})> _readCachedUsers() async {
    try {
      final usersData = await _localDataManager.readUsers();
      if (usersData.isEmpty) {
        return (users: <User>[], appVersion: '');
      }
      final header = usersData.first.split('-');
      if (header.length != 2) {
        return (users: <User>[], appVersion: '');
      }
      final decoded = UsersLocalCache.decodeBody(usersData.sublist(1));
      if (decoded == null) {
        debugPrint(
          'UsersRepository: discarding local users cache (unreadable or scrambled)',
        );
        return (users: <User>[], appVersion: header[1]);
      }
      return (users: decoded, appVersion: header[1]);
    } catch (e) {
      debugPrint('UsersRepository: local users cache read failed: $e');
      return (users: <User>[], appVersion: '');
    }
  }
}
