"""Calendar window for season programme fills.

Matches `SeasonFillPlanner` in the Flutter app. Weekdays use the same
numbering: 1 = Monday … 7 = Sunday. The window includes today and runs
through `today + horizon_weeks * 7 - 1`, then stops at the season end.
"""

from __future__ import annotations

from datetime import date, datetime, timedelta
from typing import Any, Iterable

from notification_schedule import as_utc, london_wall

MIN_HORIZON_WEEKS = 1
MAX_HORIZON_WEEKS = 12
DEFAULT_HORIZON_WEEKS = 4


def clamp_horizon_weeks(raw: Any) -> int:
    try:
        weeks = int(raw)
    except (TypeError, ValueError):
        return DEFAULT_HORIZON_WEEKS
    return min(MAX_HORIZON_WEEKS, max(MIN_HORIZON_WEEKS, weeks))


def dart_weekday(day: date) -> int:
    """Python Monday=0 … Sunday=6, Dart Monday=1 … Sunday=7."""
    return day.weekday() + 1


def london_today(now: datetime) -> date:
    utc = as_utc(now)
    assert utc is not None
    return london_wall(utc).date()


def dates_to_create(
    *,
    days_of_week: Iterable[int],
    horizon_weeks: int,
    season_start: date,
    season_end: date,
    today: date,
    existing_dates: Iterable[date] = (),
) -> list[date]:
    days = {day for day in days_of_week if isinstance(day, int) and 1 <= day <= 7}
    if not days or season_end < season_start:
        return []
    weeks = clamp_horizon_weeks(horizon_weeks)
    window_start = today if today > season_start else season_start
    horizon_end = today + timedelta(days=weeks * 7 - 1)
    window_end = horizon_end if horizon_end < season_end else season_end
    if window_end < window_start:
        return []
    taken = set(existing_dates)
    cursor = window_start
    results: list[date] = []
    while cursor <= window_end:
        if dart_weekday(cursor) in days and cursor not in taken:
            results.append(cursor)
        cursor += timedelta(days=1)
    return results


def dates_for_line(
    line: dict[str, Any],
    *,
    season_start: date,
    season_end: date,
    today: date,
    existing_dates: Iterable[date] = (),
) -> list[date]:
    if line.get('Enabled') is not True:
        return []
    template_id = str(line.get('DayTemplateId') or '').strip()
    event_type_id = str(line.get('EventTypePostId') or '').strip()
    if not template_id or not event_type_id:
        return []
    return dates_to_create(
        days_of_week=line.get('DaysOfWeek') or [],
        horizon_weeks=line.get('HorizonWeeks') or DEFAULT_HORIZON_WEEKS,
        season_start=season_start,
        season_end=season_end,
        today=today,
        existing_dates=existing_dates,
    )
