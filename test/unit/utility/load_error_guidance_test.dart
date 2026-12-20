import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/utility/load_error_guidance.dart';

void main() {
  group('LoadErrorGuidance.suggestsOpenInDedicatedBrowser', () {
    test('matches the Messenger IndexedDB closing error', () {
      const error = "InvalidStateError: Failed to execute 'transaction' on "
          "'IDBDatabase': The database connection is closing.";
      expect(LoadErrorGuidance.suggestsOpenInDedicatedBrowser(error), isTrue);
    });

    test('matches IndexedDB by name', () {
      expect(
        LoadErrorGuidance.suggestsOpenInDedicatedBrowser(
          Exception('IndexedDB open failed'),
        ),
        isTrue,
      );
    });

    test('ignores ordinary fetch failures', () {
      expect(
        LoadErrorGuidance.suggestsOpenInDedicatedBrowser(
          Exception('permission-denied'),
        ),
        isFalse,
      );
      expect(LoadErrorGuidance.suggestsOpenInDedicatedBrowser(null), isFalse);
    });

    test('unwraps a captured IndexedDB failure', () {
      final captured = LoadFailure.capture(
        Exception('IndexedDB open failed'),
        StackTrace.current,
      );
      expect(
        LoadErrorGuidance.suggestsOpenInDedicatedBrowser(captured),
        isTrue,
      );
    });
  });

  group('LoadErrorGuidance.shareableDetails', () {
    test('includes the page URL and error text', () {
      final text = LoadErrorGuidance.shareableDetails(
        error: Exception('boom'),
        pageUrl: 'https://ctrim.org/churches/abc/pastors',
      );
      expect(text, contains('https://ctrim.org/churches/abc/pastors'));
      expect(text, contains('boom'));
    });

    test('includes a captured stack trace', () {
      final stack = StackTrace.current;
      final text = LoadErrorGuidance.shareableDetails(
        error: LoadFailure.capture(Exception('permission-denied'), stack),
        pageUrl: 'https://ctrim.org/personal',
      );
      expect(text, contains('permission-denied'));
      expect(text, contains('Stack:'));
      expect(text, contains(stack.toString().trim().split('\n').first));
    });
  });

  group('LoadFailure', () {
    test('toString stays the original error text', () {
      final captured = LoadFailure.capture(Exception('permission-denied'));
      expect(captured.toString(), contains('permission-denied'));
      expect(LoadFailure.unwrap(captured).toString(),
          contains('permission-denied'));
    });
  });
}
