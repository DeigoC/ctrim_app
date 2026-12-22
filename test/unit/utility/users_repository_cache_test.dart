import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/utility/cache/local_data_manager.dart';
import 'package:ctrim_app/utility/cache/users_local_cache.dart';
import 'package:ctrim_app/utility/users_repository.dart';

class _FakeUsersLocalDataManager extends LocalDataManager {
  _FakeUsersLocalDataManager({
    this.usersLines = const <String>[],
    this.readError,
  });

  final List<String> usersLines;
  final Object? readError;

  @override
  Future<List<String>> readUsers() async {
    final error = readError;
    if (error != null) throw error;
    return usersLines;
  }
}

void main() {
  const closingError =
      "InvalidStateError: Failed to execute 'transaction' on "
      "'IDBDatabase': The database connection is closing.";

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
}
