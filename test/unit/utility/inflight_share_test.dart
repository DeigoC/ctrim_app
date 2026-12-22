import 'dart:async';

import 'package:ctrim_app/utility/inflight_share.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('InflightShare', () {
    test('overlapping callers share one start', () async {
      final share = InflightShare<String>();
      final gate = Completer<String>();
      var starts = 0;

      Future<String> start() {
        starts++;
        return gate.future;
      }

      final first = share.share(forceRefresh: false, start: start);
      final second = share.share(forceRefresh: false, start: start);

      expect(starts, 1);
      expect(identical(first, second), isTrue);

      gate.complete('users');
      expect(await first, 'users');
      expect(await second, 'users');
    });

    test('a later call starts again after the inflight fetch settles',
        () async {
      final share = InflightShare<int>();
      var starts = 0;

      Future<int> start() async {
        starts++;
        return starts;
      }

      expect(await share.share(forceRefresh: false, start: start), 1);
      expect(await share.share(forceRefresh: false, start: start), 2);
      expect(starts, 2);
    });

    test('force refresh waits for a cache-aware fetch, then starts its own',
        () async {
      final share = InflightShare<String>();
      final cacheAware = Completer<String>();
      var starts = 0;
      final startedForce = <bool>[];

      Future<String> start({required bool forceRefresh}) {
        starts++;
        startedForce.add(forceRefresh);
        if (!forceRefresh) return cacheAware.future;
        return Future<String>.value('forced');
      }

      final first = share.share(
        forceRefresh: false,
        start: () => start(forceRefresh: false),
      );
      final forced = share.share(
        forceRefresh: true,
        start: () => start(forceRefresh: true),
      );

      expect(starts, 1);
      cacheAware.complete('cached');
      expect(await first, 'cached');
      expect(await forced, 'forced');
      expect(starts, 2);
      expect(startedForce, [false, true]);
    });

    test('overlapping force refreshes share one start', () async {
      final share = InflightShare<String>();
      final gate = Completer<String>();
      var starts = 0;

      Future<String> start() {
        starts++;
        return gate.future;
      }

      final first = share.share(forceRefresh: true, start: start);
      final second = share.share(forceRefresh: true, start: start);
      expect(starts, 1);

      gate.complete('forced');
      expect(await first, 'forced');
      expect(await second, 'forced');
    });

    test('a failed fetch clears inflight so the next call retries', () async {
      final share = InflightShare<String>();
      var starts = 0;

      Future<String> start() async {
        starts++;
        if (starts == 1) throw StateError('offline');
        return 'users';
      }

      await expectLater(
        share.share(forceRefresh: false, start: start),
        throwsStateError,
      );
      expect(await share.share(forceRefresh: false, start: start), 'users');
      expect(starts, 2);
    });

    test('force refresh still runs after a failed cache-aware fetch', () async {
      final share = InflightShare<String>();
      final cacheAware = Completer<String>();
      var starts = 0;

      final first = share.share(
        forceRefresh: false,
        start: () {
          starts++;
          return cacheAware.future;
        },
      );
      final forced = share.share(
        forceRefresh: true,
        start: () async {
          starts++;
          return 'forced';
        },
      );

      cacheAware.completeError(StateError('offline'));
      await expectLater(first, throwsStateError);
      expect(await forced, 'forced');
      expect(starts, 2);
    });
  });
}
