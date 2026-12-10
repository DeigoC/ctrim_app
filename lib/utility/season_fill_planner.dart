import '../models/season_programme.dart';

/// Dates a season line still needs, as calendar days.
///
/// The window starts at the later of [today] and the season start, and ends
/// at the earlier of the season end and `today + horizonWeeks×7 − 1 day`
/// (inclusive). Dates before [today] are not backfilled. A date already in
/// [existingDates] is skipped. Callers pass Europe/London calendar days;
/// the time of day on those values is ignored.
class SeasonFillPlanner {
  static List<DateTime> datesToCreate({
    required Iterable<int> daysOfWeek,
    required int horizonWeeks,
    required DateTime seasonStart,
    required DateTime seasonEnd,
    required DateTime today,
    Iterable<DateTime> existingDates = const [],
  }) {
    final days = daysOfWeek.where((day) => day >= 1 && day <= 7).toSet();
    if (days.isEmpty) return const [];
    final weeks = SeasonProgrammeLine.clampHorizonWeeks(horizonWeeks);
    final start = SeasonProgrammeDates.dateOnly(seasonStart);
    final end = SeasonProgrammeDates.dateOnly(seasonEnd);
    final todayDay = SeasonProgrammeDates.dateOnly(today);
    if (end.isBefore(start)) return const [];

    final windowStart = todayDay.isAfter(start) ? todayDay : start;
    final horizonEnd = SeasonProgrammeDates.addDays(todayDay, weeks * 7 - 1);
    final windowEnd = horizonEnd.isBefore(end) ? horizonEnd : end;
    if (windowEnd.isBefore(windowStart)) return const [];

    final taken = existingDates.map(SeasonProgrammeDates.dateOnly).toSet();
    final results = <DateTime>[];
    for (var cursor = windowStart;
        !cursor.isAfter(windowEnd);
        cursor = SeasonProgrammeDates.addDays(cursor, 1)) {
      if (!days.contains(cursor.weekday)) continue;
      if (taken.contains(cursor)) continue;
      results.add(cursor);
    }
    return results;
  }

  /// Cron gate: disabled lines, lines without a day template, and lines
  /// that do not yet have an event-type post produce no dates.
  static List<DateTime> datesForLine({
    required SeasonProgrammeLine line,
    required DateTime seasonStart,
    required DateTime seasonEnd,
    required DateTime today,
    Iterable<DateTime> existingDates = const [],
  }) {
    if (!line.enabled) return const [];
    if (line.dayTemplateId.isEmpty || !line.hasEventTypePost) return const [];
    return datesToCreate(
      daysOfWeek: line.daysOfWeek,
      horizonWeeks: line.horizonWeeks,
      seasonStart: seasonStart,
      seasonEnd: seasonEnd,
      today: today,
      existingDates: existingDates,
    );
  }
}
