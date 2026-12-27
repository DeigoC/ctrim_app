import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/devotional_journal.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/utility/devotional_review.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('week dates run oldest first across the late window', () {
    expect(
      DevotionalReview.weekDates(today: '2026-12-27'),
      [
        '2026-12-20',
        '2026-12-21',
        '2026-12-22',
        '2026-12-23',
        '2026-12-24',
        '2026-12-25',
        '2026-12-26',
        '2026-12-27',
      ],
    );
  });

  test('group people include listed leaders and active linked members', () {
    final group = CellGroup(
      id: 'cg-1',
      name: 'Tuesday',
      leaderUserIds: const ['lead-1'],
    );
    final roster = CellGroupRoster(
      members: [
        CellGroupRosterMember(userId: 'u1', displayName: 'Mel'),
        CellGroupRosterMember(
          userId: 'u2',
          displayName: 'Left',
          status: CellGroupMemberStatus.inactive,
        ),
        CellGroupRosterMember(displayName: 'Free text'),
      ],
    );
    expect(
      DevotionalReview.peopleIdsForGroup(group: group, roster: roster).toSet(),
      {'lead-1', 'u1'},
    );
  });

  test('placeholders stay off the week grid', () {
    expect(
      DevotionalReview.includeProfile(
        User(
          id: 'p1',
          forname: 'Pat',
          surname: 'Placeholder',
          isPlaceholder: true,
        ),
      ),
      isFalse,
    );
  });

  test('summary counts submitted days without note text', () {
    final summary = DevotionalReview.summaryFor(
      progress: {
        '2026-12-27': DevotionalProgress(
          date: '2026-12-27',
          submittedAt: DateTime.utc(2026, 12, 27, 18),
        ),
      },
      today: '2026-12-27',
    );
    expect(summary.submittedCount, 1);
    expect(summary.days.first.date, '2026-12-27');
  });
}
