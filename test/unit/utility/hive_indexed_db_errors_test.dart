import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/utility/cache/hive_cache_io.dart';
import 'package:ctrim_app/utility/cache/hive_indexed_db_errors.dart';
import 'package:ctrim_app/utility/load_error_guidance.dart';

void main() {
  const closingError =
      "InvalidStateError: Failed to execute 'transaction' on "
      "'IDBDatabase': The database connection is closing.";
  const closedBoxError = 'HiveError: Box has already been closed.';
  const missingBoxError =
      'HiveError: Box not found. Did you forget to call Hive.openBox()?';

  group('HiveIndexedDbErrors.isClosingConnection', () {
    test('matches the registration IndexedDB closing error', () {
      expect(HiveIndexedDbErrors.isClosingConnection(closingError), isTrue);
      expect(
        LoadErrorGuidance.suggestsOpenInDedicatedBrowser(closingError),
        isTrue,
      );
    });

    test('matches WebKit Indexed Database server lost', () {
      expect(
        HiveIndexedDbErrors.isClosingConnection(
          Exception(
            'UnknownError: Connection to Indexed Database server lost.',
          ),
        ),
        isTrue,
      );
    });

    test('ignores ordinary fetch failures', () {
      expect(
        HiveIndexedDbErrors.isClosingConnection(
          Exception('permission-denied'),
        ),
        isFalse,
      );
      expect(HiveIndexedDbErrors.isClosingConnection(null), isFalse);
    });
  });

  group('HiveIndexedDbErrors.shouldReopen', () {
    test('matches a closed or missing Hive box', () {
      expect(HiveIndexedDbErrors.shouldReopen(closedBoxError), isTrue);
      expect(HiveIndexedDbErrors.shouldReopen(missingBoxError), isTrue);
      expect(HiveIndexedDbErrors.shouldReopen(closingError), isTrue);
    });

    test('ignores ordinary fetch failures', () {
      expect(
        HiveIndexedDbErrors.shouldReopen(Exception('permission-denied')),
        isFalse,
      );
    });
  });

  group('HiveIndexedDbErrors.runWithRecovery', () {
    test('reopens and retries once after a closing connection', () async {
      var attempts = 0;
      var reopenCount = 0;

      final result = await HiveIndexedDbErrors.runWithRecovery<int>(
        action: () async {
          attempts++;
          if (attempts == 1) {
            throw Exception(closingError);
          }
          return 7;
        },
        reopen: () async {
          reopenCount++;
        },
      );

      expect(result, 7);
      expect(attempts, 2);
      expect(reopenCount, 1);
    });

    test('reopens and retries once after a closed Hive box', () async {
      var attempts = 0;
      var reopenCount = 0;

      final result = await HiveIndexedDbErrors.runWithRecovery<int>(
        action: () async {
          attempts++;
          if (attempts == 1) {
            throw Exception(closedBoxError);
          }
          return 3;
        },
        reopen: () async {
          reopenCount++;
        },
      );

      expect(result, 3);
      expect(attempts, 2);
      expect(reopenCount, 1);
    });

    test('does not reopen for unrelated errors', () async {
      var reopenCount = 0;

      await expectLater(
        HiveIndexedDbErrors.runWithRecovery<void>(
          action: () async {
            throw Exception('permission-denied');
          },
          reopen: () async {
            reopenCount++;
          },
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('permission-denied'),
          ),
        ),
      );
      expect(reopenCount, 0);
    });

    test('does not reopen when recover is false', () async {
      var reopenCount = 0;

      await expectLater(
        HiveIndexedDbErrors.runWithRecovery<void>(
          action: () async {
            throw Exception(closingError);
          },
          reopen: () async {
            reopenCount++;
          },
          recover: false,
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('database connection is closing'),
          ),
        ),
      );
      expect(reopenCount, 0);
    });

    test('surfaces a second closing failure after retry', () async {
      var attempts = 0;

      await expectLater(
        HiveIndexedDbErrors.runWithRecovery<void>(
          action: () async {
            attempts++;
            throw Exception(closingError);
          },
          reopen: () async {},
        ),
        throwsA(
          isA<Exception>().having(
            (e) => e.toString(),
            'message',
            contains('database connection is closing'),
          ),
        ),
      );
      expect(attempts, 2);
    });
  });

  group('HiveCacheIo', () {
    test('readOr returns the fallback when the cache read throws', () async {
      final value = await HiveCacheIo.readOr<List<String>>(
        () async => throw Exception(closingError),
        <String>[],
        label: 'cache read',
      );
      expect(value, isEmpty);
    });

    test('writeBestEffort returns false when the cache write throws', () async {
      final wrote = await HiveCacheIo.writeBestEffort(
        () async => throw Exception(closingError),
        label: 'cache write',
      );
      expect(wrote, isFalse);
    });

    test('writeBestEffort returns true when the cache write succeeds',
        () async {
      var wroteValue = 0;
      final wrote = await HiveCacheIo.writeBestEffort(
        () async {
          wroteValue = 1;
        },
        label: 'cache write',
      );
      expect(wrote, isTrue);
      expect(wroteValue, 1);
    });
  });
}
