import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/utility/cache/local_data_manager.dart';
import 'package:ctrim_app/utility/event_heads_repository.dart';

class _FakeHeadsLocalDataManager extends LocalDataManager {
  _FakeHeadsLocalDataManager({
    this.heads = const <Map<String, dynamic>>[],
    this.readError,
  });

  final List<Map<String, dynamic>> heads;
  final Object? readError;

  @override
  Future<List<Map<String, dynamic>>> readEventHeads() async {
    final error = readError;
    if (error != null) throw error;
    return heads;
  }
}

void main() {
  const closingError =
      "InvalidStateError: Failed to execute 'transaction' on "
      "'IDBDatabase': The database connection is closing.";

  group('EventHeadsRepository.readCachedEventHeadsIfPresent', () {
    test('returns an empty list when the Hive read throws', () async {
      final repository = EventHeadsRepository(
        localDataManager: _FakeHeadsLocalDataManager(
          readError: Exception(closingError),
        ),
      );

      expect(await repository.readCachedEventHeadsIfPresent(), isEmpty);
    });

    test('returns decoded heads when the Hive snapshot is readable', () async {
      final head = EventHead(id: 'post-1', title: 'Sunday Gathering');
      final repository = EventHeadsRepository(
        localDataManager: _FakeHeadsLocalDataManager(
          heads: [
            {'id': head.id, ...head.toCacheJson()},
          ],
        ),
      );

      final heads = await repository.readCachedEventHeadsIfPresent();
      expect(heads, hasLength(1));
      expect(heads.single.id, 'post-1');
      expect(heads.single.title, 'Sunday Gathering');
    });
  });
}
