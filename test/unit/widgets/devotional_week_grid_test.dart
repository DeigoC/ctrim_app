import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/devotional_review.dart';
import 'package:ctrim_app/widgets/devotionals/devotional_week_grid.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the week grid shows submitted and not submitted days',
      (tester) async {
    final user = User(
      id: 'u1',
      forname: 'Mel',
      surname: 'Member',
    );
    final person = DevotionalReviewPerson(
      userId: user.id,
      user: user,
      summary: DevotionalReview.summaryFor(
        progress: {
          '2026-12-27': DevotionalProgress(
            date: '2026-12-27',
            submittedAt: DateTime.utc(2026, 12, 27, 18),
          ),
        },
        today: '2026-12-27',
      ),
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
          body: DevotionalWeekGrid(
            people: [person],
            dates: DevotionalReview.weekDates(today: '2026-12-27'),
            today: '2026-12-27',
          ),
        ),
      ),
    );

    expect(find.text('Mel Member'), findsOneWidget);
    expect(find.text('Submitted'), findsOneWidget);
    expect(find.text('Not submitted'), findsNWidgets(7));
    expect(find.text('Your notes'), findsNothing);

    final submitted = tester.getSize(find.text('Submitted'));
    expect(submitted.height, lessThan(22));
    final width = DevotionalWeekGrid.dayColumnWidth(
      tester.element(find.byType(DevotionalWeekGrid)),
    );
    expect(width, greaterThanOrEqualTo(submitted.width + 8));
  });
}
