"""Parse Cloud Scheduler ScheduleTime for firebase_functions 0.1.x.

The installed SDK parses ``X-CloudScheduler-ScheduleTime`` with
``%Y-%m-%dT%H:%M:%S%z``. That format rejects fractional seconds.
Cloud Scheduler now sends values such as ``2026-12-25T09:30:01.372738Z``,
so the decorator raises before ``dispatch_scheduled_notifications`` or
``fill_season_programmes`` runs.

This helper accepts RFC3339 with or without a fraction (``Z`` or offset).
``tolerate_fractional_schedule_time`` rewrites the header to a whole-second
``Z`` stamp the SDK can parse, then the original decorated handler runs.
"""

from __future__ import annotations

import functools
import re
from datetime import datetime, timedelta, timezone
from typing import Any, Callable

from flask import Request

_SCHEDULE_TIME_HEADER = 'X-CloudScheduler-ScheduleTime'
_SCHEDULE_TIME_ENVIRON = 'HTTP_X_CLOUDSCHEDULER_SCHEDULETIME'

_RFC3339 = re.compile(
    r'^(?P<head>\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})'
    r'(?:\.(?P<frac>\d+))?'
    r'(?P<tz>Z|z|[+-]\d{2}:?\d{2})$'
)


def parse_cloud_scheduler_time(value: str) -> datetime:
    """Return an aware datetime for a Cloud Scheduler RFC3339 stamp."""
    text = str(value or '').strip()
    match = _RFC3339.match(text)
    if match is None:
        raise ValueError(f'Invalid Cloud Scheduler time: {value!r}')

    frac = match.group('frac') or ''
    microsecond = int((frac + '000000')[:6]) if frac else 0
    naive = datetime.strptime(match.group('head'), '%Y-%m-%dT%H:%M:%S').replace(
        microsecond=microsecond,
    )
    tz_text = match.group('tz')
    if tz_text in ('Z', 'z'):
        return naive.replace(tzinfo=timezone.utc)

    sign = 1 if tz_text[0] == '+' else -1
    digits = tz_text[1:].replace(':', '')
    hours = int(digits[:2])
    minutes = int(digits[2:])
    offset = timezone(sign * timedelta(hours=hours, minutes=minutes))
    return naive.replace(tzinfo=offset)


def sdk_schedule_time_header(instant: datetime) -> str:
    """Whole-second UTC stamp that firebase_functions 0.1.2 can parse."""
    utc = instant.astimezone(timezone.utc).replace(microsecond=0)
    return utc.strftime('%Y-%m-%dT%H:%M:%SZ')


def rewrite_schedule_time_request(request: Request) -> Request:
    """Give the SDK a ScheduleTime header it can parse. Manual invokes stay as-is."""
    raw = request.headers.get(_SCHEDULE_TIME_HEADER)
    if raw is None:
        return request
    rewritten = sdk_schedule_time_header(parse_cloud_scheduler_time(raw))
    if rewritten == raw:
        return request
    environ = dict(request.environ)
    environ[_SCHEDULE_TIME_ENVIRON] = rewritten
    return Request(environ)


def tolerate_fractional_schedule_time(
    handler: Callable[[Any], Any],
) -> Callable[[Any], Any]:
    """Run before the SDK decorator so a fractional header cannot 500 the tick."""

    @functools.wraps(handler)
    def wrapped(request: Request):
        return handler(rewrite_schedule_time_request(request))

    for attr in ('__firebase_endpoint__', '__required_apis'):
        if hasattr(handler, attr):
            setattr(wrapped, attr, getattr(handler, attr))
    return wrapped
