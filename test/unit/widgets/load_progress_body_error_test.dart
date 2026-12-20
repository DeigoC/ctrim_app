import 'package:ctrim_app/utility/load_error_guidance.dart';
import 'package:ctrim_app/widgets/common/load_progress_body.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a permission-denied load error can be copied', (tester) async {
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

    final error = LoadFailure.capture(
      Exception(
          '[cloud_firestore/permission-denied] Missing or insufficient permissions.'),
      StackTrace.fromString('#0 fake load (package:ctrim_app/fake.dart:1:1)'),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: LoadProgressBody(
            message: 'Loading…',
            completedSteps: 0,
            totalSteps: 1,
            error: error,
            errorTitle: 'Could not load church',
          ),
        ),
      ),
    );

    expect(find.text('Could not load church'), findsOneWidget);
    expect(find.textContaining('permission-denied'), findsOneWidget);
    expect(find.text('Copy error details'), findsOneWidget);

    await tester.tap(find.text('Copy error details'));
    await tester.pump();

    expect(find.text('Error details copied'), findsOneWidget);
    expect(clipboard, isNotEmpty);
    expect(clipboard.single, contains('permission-denied'));
    expect(clipboard.single, contains('Stack:'));
    expect(clipboard.single, contains('fake load'));
  });
}
