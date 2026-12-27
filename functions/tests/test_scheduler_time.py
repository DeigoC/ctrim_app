"""ScheduleTime parse must accept fractional seconds so cron ticks reach handlers."""

import unittest
from datetime import datetime, timezone
from unittest.mock import patch

from firebase_functions import scheduler_fn
from flask import Flask

from scheduler_time import (
    parse_cloud_scheduler_time,
    sdk_schedule_time_header,
    tolerate_fractional_schedule_time,
)


FRACTIONAL_Z = '2026-12-25T09:30:01.372738Z'
FRACTIONAL_OFFSET = '2025-10-17T16:50:00.510855-07:00'
WHOLE_Z = '2026-12-25T09:30:01Z'


def _utc(*parts) -> datetime:
    return datetime(*parts, tzinfo=timezone.utc)


class ParseCloudSchedulerTimeTests(unittest.TestCase):
    def test_parses_whole_second_zulu(self):
        parsed = parse_cloud_scheduler_time(WHOLE_Z)
        self.assertEqual(parsed, _utc(2026, 12, 25, 9, 30, 1))

    def test_parses_fractional_zulu(self):
        parsed = parse_cloud_scheduler_time(FRACTIONAL_Z)
        self.assertEqual(
            parsed,
            datetime(2026, 12, 25, 9, 30, 1, 372738, tzinfo=timezone.utc),
        )

    def test_parses_fractional_offset(self):
        parsed = parse_cloud_scheduler_time(FRACTIONAL_OFFSET)
        self.assertEqual(
            parsed.astimezone(timezone.utc),
            datetime(2025, 10, 17, 23, 50, 0, 510855, tzinfo=timezone.utc),
        )

    def test_parses_offset_without_colon(self):
        parsed = parse_cloud_scheduler_time('2026-12-25T09:30:01+0000')
        self.assertEqual(parsed, _utc(2026, 12, 25, 9, 30, 1))

    def test_rejects_garbage(self):
        with self.assertRaises(ValueError):
            parse_cloud_scheduler_time('not-a-time')

    def test_sdk_header_drops_fraction(self):
        parsed = parse_cloud_scheduler_time(FRACTIONAL_Z)
        self.assertEqual(sdk_schedule_time_header(parsed), WHOLE_Z)


class TolerateFractionalScheduleTimeTests(unittest.TestCase):
    def setUp(self):
        self.app = Flask(__name__)

    def _call(self, handler, schedule_time):
        headers = {'X-CloudScheduler-JobName': 'job'}
        if schedule_time is not None:
            headers['X-CloudScheduler-ScheduleTime'] = schedule_time
        with self.app.test_request_context('/', headers=headers):
            from flask import request
            return handler(request)

    def test_unpatched_sdk_rejects_fractional_header(self):
        seen = []

        @scheduler_fn.on_schedule(
            schedule='*/15 * * * *',
            timezone=scheduler_fn.Timezone('Europe/London'),
        )
        def probe(event: scheduler_fn.ScheduledEvent) -> None:
            seen.append(event.schedule_time)

        with self.assertRaises(ValueError):
            self._call(probe, FRACTIONAL_Z)
        self.assertEqual(seen, [])

    def test_wrapper_lets_fractional_header_reach_handler(self):
        seen = []

        @scheduler_fn.on_schedule(
            schedule='*/15 * * * *',
            timezone=scheduler_fn.Timezone('Europe/London'),
        )
        def probe(event: scheduler_fn.ScheduledEvent) -> None:
            seen.append(event.schedule_time)

        probe = tolerate_fractional_schedule_time(probe)
        response = self._call(probe, FRACTIONAL_Z)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(seen, [_utc(2026, 12, 25, 9, 30, 1)])
        self.assertTrue(hasattr(probe, '__firebase_endpoint__'))

    def test_wrapper_keeps_manual_invoke_without_header(self):
        seen = []

        @scheduler_fn.on_schedule(
            schedule='*/15 * * * *',
            timezone=scheduler_fn.Timezone('Europe/London'),
        )
        def probe(event: scheduler_fn.ScheduledEvent) -> None:
            seen.append(event.job_name)

        probe = tolerate_fractional_schedule_time(probe)
        response = self._call(probe, None)
        self.assertEqual(response.status_code, 200)
        self.assertEqual(seen, ['job'])


class CronEntryPointTests(unittest.TestCase):
    def setUp(self):
        self.app = Flask(__name__)

    def _tick(self, handler, schedule_time=FRACTIONAL_Z):
        with self.app.test_request_context(
            '/',
            headers={
                'X-CloudScheduler-ScheduleTime': schedule_time,
                'X-CloudScheduler-JobName': 'job',
            },
        ):
            from flask import request
            return handler(request)

    def test_dispatch_enters_handler_on_fractional_tick(self):
        import main

        seen = {}

        def capture(db, now=None):
            seen['now'] = now
            return None

        with patch.object(main, 'firestore') as firestore_mod, patch.object(
            main, 'run_scheduled_notifications', side_effect=capture
        ), patch.object(main, 'run_devotional_reminders'):
            firestore_mod.client.return_value = object()
            response = self._tick(main.dispatch_scheduled_notifications)

        self.assertEqual(response.status_code, 200)
        self.assertEqual(seen['now'], _utc(2026, 12, 25, 9, 30, 1))
        self.assertTrue(
            hasattr(main.dispatch_scheduled_notifications, '__firebase_endpoint__')
        )

    def test_fill_season_programmes_enters_handler_on_fractional_tick(self):
        import main

        seen = {}

        def capture(db, now=None):
            seen['now'] = now
            return {'posts': 0, 'seasons': 0}

        with patch.object(main, 'firestore') as firestore_mod, patch.object(
            main, 'run_season_programme_fill', side_effect=capture
        ):
            firestore_mod.client.return_value = object()
            response = self._tick(main.fill_season_programmes)

        self.assertEqual(response.status_code, 200)
        self.assertEqual(seen['now'], _utc(2026, 12, 25, 9, 30, 1))
        self.assertTrue(
            hasattr(main.fill_season_programmes, '__firebase_endpoint__')
        )
