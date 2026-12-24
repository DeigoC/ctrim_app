import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:ctrim_app/firebase/db_managers/id_tracker.dart';
import 'package:ctrim_app/firebase/db_managers/user_db_manager.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/utility/app_context.dart';
import 'package:ctrim_app/utility/cache/local_data_manager.dart';
import 'package:ctrim_app/utility/cache/persist_users_local_cache.dart';
import 'package:ctrim_app/utility/cache/users_local_cache.dart';
import 'package:ctrim_app/utility/users_repository.dart';

class _FakeUsersLocalDataManager extends LocalDataManager {
  _FakeUsersLocalDataManager({
    List<String> usersLines = const <String>[],
    this.readError,
    this.directoryComplete = true,
    this.localLastUpdate = 0,
  }) : usersLines = List<String>.from(usersLines);

  List<String> usersLines;
  final Object? readError;
  bool directoryComplete;
  int localLastUpdate;

  @override
  Future<List<String>> readUsers() async {
    final error = readError;
    if (error != null) throw error;
    return usersLines;
  }

  @override
  Future<bool> readUsersDirectoryComplete() async => directoryComplete;

  @override
  Future<int> readCollectionLastUpdate(String sectionKey) async =>
      localLastUpdate;

  @override
  Future<void> writeUsersList(String content) async {
    usersLines = content.split('\n');
  }

  @override
  Future<void> writeCollectionLastUpdate(String sectionKey, int value) async {
    localLastUpdate = value;
  }

  @override
  Future<void> writeUsersDirectoryComplete(bool complete) async {
    directoryComplete = complete;
  }

  @override
  Future<void> writeLastUsersFetch() async {}
}

class _FakeUserDBManager extends UserDBManager {
  _FakeUserDBManager({
    this.byId = const {},
    this.allUsers = const [],
    this.guestUsers = const [],
  });

  final Map<String, User> byId;
  final List<User> allUsers;
  final List<User> guestUsers;
  List<String>? lastBatch;
  int fetchAllCalls = 0;
  int fetchGuestCalls = 0;

  @override
  Future<List<User>> fetchUsersByIds(Iterable<String> ids) async {
    lastBatch = ids.toList();
    return [
      for (final id in ids)
        if (byId[id] != null) byId[id]!,
    ];
  }

  @override
  Future<List<User>> fetchAllUsers() async {
    fetchAllCalls++;
    return allUsers;
  }

  @override
  Future<List<User>> fetchGuestDirectoryUsers() async {
    fetchGuestCalls++;
    return guestUsers;
  }
}

class _FakeIDTracker extends IDTrackerDBManager {
  _FakeIDTracker(this.lastUpdate);

  final int lastUpdate;

  @override
  Future<int> fetchLastUpdate(String doc) async => lastUpdate;
}

void main() {
  const closingError = "InvalidStateError: Failed to execute 'transaction' on "
      "'IDBDatabase': The database connection is closing.";

  setUp(() {
    PackageInfo.setMockInitialValues(
      appName: 'CTRIM',
      packageName: 'ctrim_app',
      version: '0.8.4',
      buildNumber: '31',
      buildSignature: '',
    );
    UsersRepository.resetFetchInflight();
  });

  tearDown(UsersRepository.resetFetchInflight);

  group('UsersRepository.readCachedUsersIfPresent', () {
    test('returns an empty list when the Hive read throws', () async {
      final repository = UsersRepository(
        localDataManager: _FakeUsersLocalDataManager(
          readError: Exception(closingError),
        ),
      );

      expect(await repository.readCachedUsersIfPresent(), isEmpty);
    });

    test('returns decoded users when the Hive snapshot is readable', () async {
      final encoded = UsersLocalCache.encode(
        lastUpdate: 12,
        appVersion: '0.8.4',
        users: [
          User(id: '7', forname: 'Ada', surname: 'Lovelace'),
        ],
      );
      final repository = UsersRepository(
        localDataManager: _FakeUsersLocalDataManager(
          usersLines: encoded.split('\n'),
        ),
      );

      final users = await repository.readCachedUsersIfPresent();
      expect(users, hasLength(1));
      expect(users.single.id, '7');
      expect(users.single.forname, 'Ada');
    });
  });

  group('UsersRepository.readCachedUsersDirectoryComplete', () {
    test('legacy missing flag reads as a complete cache', () async {
      final repository = UsersRepository(
        localDataManager: _FakeUsersLocalDataManager(),
      );
      expect(await repository.readCachedUsersDirectoryComplete(), isTrue);
    });

    test('slim guest cache is incomplete', () async {
      final repository = UsersRepository(
        localDataManager: _FakeUsersLocalDataManager(directoryComplete: false),
      );
      expect(await repository.readCachedUsersDirectoryComplete(), isFalse);
    });
  });

  group('UsersRepository.fillMissingUsers', () {
    test('batch-gets missing ids into RAM and skips ones already present',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final present = User(id: 'u1', forname: 'Ada', surname: 'Bee');
      final missing = User(
        id: 'p1',
        forname: 'Pat',
        surname: 'Kay',
        isPlaceholder: true,
      );
      final app = AppContext(
        prefInstance: prefs,
        cacheDir: null,
        appDir: null,
      )..addOrUpdateUser(present);
      final db = _FakeUserDBManager(byId: {'p1': missing, 'u1': present});
      final repository = UsersRepository(userDBManager: db);

      await repository.fillMissingUsers(app: app, ids: ['u1', 'p1', 'p1']);

      expect(db.lastBatch, ['p1']);
      expect(app.userById('p1')?.forname, 'Pat');
      expect(app.userById('u1'), same(present));
    });
  });

  group('UsersRepository.fetchUsersWithMeta', () {
    final linked = User(
      id: 'u1',
      forname: 'Ada',
      surname: 'Bee',
      authID: 'auth-1',
    );
    final placeholder = User(
      id: 'p1',
      forname: 'Pat',
      surname: 'Kay',
      isPlaceholder: true,
    );

    test('guest fetch uses the slim query and drops placeholders', () async {
      final local = _FakeUsersLocalDataManager();
      final db = _FakeUserDBManager(
        allUsers: [linked, placeholder],
        guestUsers: [linked, placeholder],
      );
      final repository = UsersRepository(
        localDataManager: local,
        userDBManager: db,
        idTracker: _FakeIDTracker(12),
      );

      final result = await repository.fetchUsersWithMeta(fullDirectory: false);

      expect(db.fetchGuestCalls, 1);
      expect(db.fetchAllCalls, 0);
      expect(result.users.map((user) => user.id), ['u1']);
      expect(result.directoryComplete, isFalse);
      expect(result.fromCache, isFalse);
      expect(local.directoryComplete, isFalse);
    });

    test('signed-in fetch uses the full collection', () async {
      final local = _FakeUsersLocalDataManager();
      final db = _FakeUserDBManager(
        allUsers: [linked, placeholder],
        guestUsers: [linked],
      );
      final repository = UsersRepository(
        localDataManager: local,
        userDBManager: db,
        idTracker: _FakeIDTracker(12),
      );

      final result = await repository.fetchUsersWithMeta();

      expect(db.fetchAllCalls, 1);
      expect(db.fetchGuestCalls, 0);
      expect(result.users.map((user) => user.id), ['u1', 'p1']);
      expect(result.directoryComplete, isTrue);
      expect(local.directoryComplete, isTrue);
    });

    test('signed-in fetch rejects a matching slim cache', () async {
      final encoded = UsersLocalCache.encode(
        lastUpdate: 12,
        appVersion: '0.8.4',
        users: [linked],
      );
      final local = _FakeUsersLocalDataManager(
        usersLines: encoded.split('\n'),
        directoryComplete: false,
        localLastUpdate: 12,
      );
      final db = _FakeUserDBManager(
        allUsers: [linked, placeholder],
        guestUsers: [linked],
      );
      final repository = UsersRepository(
        localDataManager: local,
        userDBManager: db,
        idTracker: _FakeIDTracker(12),
      );

      final result = await repository.fetchUsersWithMeta();

      expect(db.fetchAllCalls, 1);
      expect(result.users.map((user) => user.id), ['u1', 'p1']);
      expect(local.directoryComplete, isTrue);
    });
  });

  group('persistUsersLocalCache', () {
    test('a later save keeps a slim cache incomplete', () async {
      final local = _FakeUsersLocalDataManager(directoryComplete: false);
      await persistUsersLocalCache(
        [User(id: 'u1', forname: 'Ada', surname: 'Bee', authID: 'auth-1')],
        lastUpdate: 12,
        localDataManager: local,
      );
      expect(local.directoryComplete, isFalse);
    });
  });
}
