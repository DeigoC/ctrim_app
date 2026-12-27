import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/utility/devotional_progress_summary.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the banner window is today plus the previous seven dates', () {
    final summary = DevotionalProgressSummary.fromProgress(
      progress: const {},
      ownOptedIn: true,
      today: '2026-12-27',
    );
    expect(summary.days.map((day) => day.date).toList(), [
      '2026-12-27',
      '2026-12-26',
      '2026-12-25',
      '2026-12-24',
      '2026-12-23',
      '2026-12-22',
      '2026-12-21',
      '2026-12-20',
    ]);
    expect(summary.visible, isTrue);
    expect(summary.submittedCount, 0);
  });

  test('submitted days count, drafts stay not submitted', () {
    final summary = DevotionalProgressSummary.fromProgress(
      progress: {
        '2026-12-27': DevotionalProgress(
          date: '2026-12-27',
          startedAt: DateTime.utc(2026, 12, 27, 9),
          submittedAt: DateTime.utc(2026, 12, 27, 18),
        ),
        '2026-12-26': DevotionalProgress(
          date: '2026-12-26',
          startedAt: DateTime.utc(2026, 12, 26, 9),
        ),
      },
      ownOptedIn: false,
      today: '2026-12-27',
    );
    expect(summary.visible, isTrue);
    expect(summary.submittedCount, 1);
    expect(summary.days.first.submitted, isTrue);
    expect(summary.days[1].submitted, isFalse);
    expect(summary.days[1].started, isTrue);
  });

  test('another person with no recent progress stays hidden', () {
    final summary = DevotionalProgressSummary.fromProgress(
      progress: const {},
      ownOptedIn: false,
      today: '2026-12-27',
    );
    expect(summary.visible, isFalse);
  });
}
