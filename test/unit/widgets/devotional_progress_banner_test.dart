import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/devotional_progress_summary.dart';
import 'package:ctrim_app/widgets/personal/devotional_progress_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the banner lists submitted and not submitted days',
      (tester) async {
    final summary = DevotionalProgressSummary.fromProgress(
      progress: {
        '2026-12-27': DevotionalProgress(
          date: '2026-12-27',
          submittedAt: DateTime.utc(2026, 12, 27, 18),
        ),
      },
      ownOptedIn: true,
      today: '2026-12-27',
    );

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: const [
          ...AppLocalizations.localizationsDelegates,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: DevotionalProgressBanner(summary: summary),
        ),
      ),
    );

    expect(
        find.text('Submitted 1 of 8 journal days this week'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('Not submitted'), findsNWidgets(7));
    expect(find.text('Your notes'), findsNothing);
  });
}
