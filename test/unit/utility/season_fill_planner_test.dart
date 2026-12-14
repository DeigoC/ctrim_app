import 'package:ctrim_app/models/season_programme.dart';
import 'package:ctrim_app/utility/season_fill_planner.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final seasonStart = DateTime(2026, 1, 1);
  final seasonEnd = DateTime(2026, 3, 31);

  group('SeasonFillPlanner.datesToCreate', () {
    test('includes today when it is a selected weekday, four weeks out', () {
      // Sunday 4 Jan 2026. Horizon 4 → through Saturday 31 Jan.
      final dates = SeasonFillPlanner.datesToCreate(
        daysOfWeek: const [7],
        horizonWeeks: 4,
        seasonStart: seasonStart,
        seasonEnd: seasonEnd,
        today: DateTime(2026, 1, 4),
      );

      expect(dates, [
        DateTime(2026, 1, 4),
        DateTime(2026, 1, 11),
        DateTime(2026, 1, 18),
        DateTime(2026, 1, 25),
      ]);
    });

    test('counts four weekdays when today is not that weekday', () {
      // Monday 5 Jan 2026. Sundays inside the 27-day window.
      final dates = SeasonFillPlanner.datesToCreate(
        daysOfWeek: const [7, 7],
        horizonWeeks: 4,
        seasonStart: seasonStart,
        seasonEnd: seasonEnd,
        today: DateTime(2026, 1, 5, 9),
      );

      expect(dates, [
        DateTime(2026, 1, 11),
        DateTime(2026, 1, 18),
        DateTime(2026, 1, 25),
        DateTime(2026, 2, 1),
      ]);
    });

    test('stops at the season end and does not backfill', () {
      final dates = SeasonFillPlanner.datesToCreate(
        daysOfWeek: const [1],
        horizonWeeks: 4,
        seasonStart: DateTime(2026, 1, 1),
        seasonEnd: DateTime(2026, 1, 12),
        today: DateTime(2026, 1, 6),
      );

      // Mondays: 5 Jan is before today. 12 Jan is the season end.
      expect(dates, [DateTime(2026, 1, 12)]);
    });

    test('waits until the season start enters the horizon', () {
      final before = SeasonFillPlanner.datesToCreate(
        daysOfWeek: const [7],
        horizonWeeks: 4,
        seasonStart: DateTime(2026, 3, 1),
        seasonEnd: DateTime(2026, 5, 31),
        today: DateTime(2026, 1, 4),
      );
      final inside = SeasonFillPlanner.datesToCreate(
        daysOfWeek: const [7],
        horizonWeeks: 4,
        seasonStart: DateTime(2026, 3, 1),
        seasonEnd: DateTime(2026, 5, 31),
        today: DateTime(2026, 2, 15),
      );

      expect(before, isEmpty);
      expect(inside, [
        DateTime(2026, 3, 1),
        DateTime(2026, 3, 8),
      ]);
    });

    test('skips a day that already has a child, ignoring the clock time', () {
      final dates = SeasonFillPlanner.datesToCreate(
        daysOfWeek: const [7],
        horizonWeeks: 2,
        seasonStart: seasonStart,
        seasonEnd: seasonEnd,
        today: DateTime(2026, 1, 4),
        existingDates: [DateTime(2026, 1, 4, 11, 0)],
      );

      expect(dates, [DateTime(2026, 1, 11)]);
    });

    test('returns nothing for an empty weekday set or a reversed season', () {
      expect(
        SeasonFillPlanner.datesToCreate(
          daysOfWeek: const [],
          horizonWeeks: 4,
          seasonStart: seasonStart,
          seasonEnd: seasonEnd,
          today: DateTime(2026, 1, 4),
        ),
        isEmpty,
      );
      expect(
        SeasonFillPlanner.datesToCreate(
          daysOfWeek: const [7],
          horizonWeeks: 4,
          seasonStart: seasonEnd,
          seasonEnd: seasonStart,
          today: DateTime(2026, 1, 4),
        ),
        isEmpty,
      );
    });

    test('returns nothing once the season has ended', () {
      expect(
        SeasonFillPlanner.datesToCreate(
          daysOfWeek: const [7],
          horizonWeeks: 4,
          seasonStart: seasonStart,
          seasonEnd: DateTime(2026, 1, 3),
          today: DateTime(2026, 1, 4),
        ),
        isEmpty,
      );
    });
  });

  group('SeasonFillPlanner.datesForLine', () {
    test('skips a disabled line and a line with no event-type post', () {
      final disabled = SeasonProgrammeLine(
        postTagId: 'tag-sun',
        dayTemplateId: 'template-sun',
        daysOfWeek: const [7],
        enabled: false,
        eventTypePostId: 'event-type-1',
      );
      final uncreated = SeasonProgrammeLine(
        postTagId: 'tag-sun',
        dayTemplateId: 'template-sun',
        daysOfWeek: const [7],
        eventTypePostId: null,
      );

      expect(
        SeasonFillPlanner.datesForLine(
          line: disabled,
          seasonStart: seasonStart,
          seasonEnd: seasonEnd,
          today: DateTime(2026, 1, 4),
        ),
        isEmpty,
      );
      expect(
        SeasonFillPlanner.datesForLine(
          line: uncreated,
          seasonStart: seasonStart,
          seasonEnd: seasonEnd,
          today: DateTime(2026, 1, 4),
        ),
        isEmpty,
      );
    });
  });

  group('SeasonFillPlanner.fillNowWouldCreate', () {
    SeasonProgrammeLine sunday({
      bool enabled = true,
      String? eventTypePostId = 'event-type-1',
      int horizonWeeks = 4,
    }) {
      return SeasonProgrammeLine(
        postTagId: 'tag-sun',
        dayTemplateId: 'template-sun',
        daysOfWeek: const [7],
        horizonWeeks: horizonWeeks,
        enabled: enabled,
        eventTypePostId: eventTypePostId,
      );
    }

    test('is on when an enabled line would create a date today', () {
      expect(
        SeasonFillPlanner.fillNowWouldCreate(
          lines: [sunday()],
          seasonStart: seasonStart,
          seasonEnd: seasonEnd,
          today: DateTime(2026, 1, 4),
        ),
        isTrue,
      );
    });

    test('is off when the season is still after the horizon window', () {
      expect(
        SeasonFillPlanner.fillNowWouldCreate(
          lines: [sunday()],
          seasonStart: DateTime(2026, 3, 1),
          seasonEnd: DateTime(2026, 5, 31),
          today: DateTime(2026, 1, 4),
        ),
        isFalse,
      );
    });

    test('is off when every date in the window is already present', () {
      expect(
        SeasonFillPlanner.fillNowWouldCreate(
          lines: [sunday(horizonWeeks: 1)],
          seasonStart: seasonStart,
          seasonEnd: seasonEnd,
          today: DateTime(2026, 1, 4),
          existingDatesByEventType: {
            'event-type-1': [DateTime(2026, 1, 4)],
          },
        ),
        isFalse,
      );
    });

    test('wizard preview does not require an event-type post yet', () {
      expect(
        SeasonFillPlanner.fillNowWouldCreate(
          lines: [sunday(eventTypePostId: null)],
          seasonStart: seasonStart,
          seasonEnd: seasonEnd,
          today: DateTime(2026, 1, 4),
          requireEventTypePost: false,
        ),
        isTrue,
      );
      expect(
        SeasonFillPlanner.fillNowWouldCreate(
          lines: [sunday(eventTypePostId: null)],
          seasonStart: seasonStart,
          seasonEnd: seasonEnd,
          today: DateTime(2026, 1, 4),
        ),
        isFalse,
      );
    });

    test('horizon label uses the longest enabled line', () {
      expect(
        SeasonFillPlanner.fillNowHorizonWeeks([
          sunday(horizonWeeks: 2),
          sunday(enabled: false, horizonWeeks: 8),
          SeasonProgrammeLine(
            postTagId: 'tag-mid',
            dayTemplateId: 'template-mid',
            daysOfWeek: const [3],
            horizonWeeks: 6,
            eventTypePostId: 'event-type-2',
          ),
        ]),
        6,
      );
    });
  });
}
