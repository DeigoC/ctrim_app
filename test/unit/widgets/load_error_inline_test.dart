import 'package:ctrim_app/utility/load_error_guidance.dart';
import 'package:ctrim_app/widgets/common/load_error_inline.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows the friendly message, retry, and copy details',
      (tester) async {
    final clipboard = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard.add((call.arguments as Map)['text'] as String);
        }
        return null;
      },
    );
    addTearDown(() {
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    var retried = false;
    final error = LoadFailure.capture(
      Exception(
          '[cloud_firestore/permission-denied] Missing or insufficient permissions.'),
      StackTrace.fromString('#0 fake load (package:ctrim_app/fake.dart:1:1)'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadErrorInline(
            message: 'Could not load location activity.',
            error: error,
            onRetry: () => retried = true,
          ),
        ),
      ),
    );

    expect(find.text('Could not load location activity.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Copy error details'), findsOneWidget);

    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(retried, isTrue);

    await tester.tap(find.text('Copy error details'));
    await tester.pump();

    expect(find.text('Error details copied'), findsOneWidget);
    expect(clipboard, isNotEmpty);
    expect(clipboard.single, contains('permission-denied'));
    expect(clipboard.single, contains('Stack:'));
    expect(clipboard.single, contains('fake load'));
  });

  testWidgets('omits retry when no callback is given', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: LoadErrorInline(
            message: 'Could not load posts',
            error: 'boom',
          ),
        ),
      ),
    );

    expect(find.text('Could not load posts'), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    expect(find.text('Copy error details'), findsOneWidget);
  });
}
