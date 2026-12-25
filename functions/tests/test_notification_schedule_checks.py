"""Timed self-checks send only to the requesting admin and never stamp LastSent."""

import io
import unittest
from contextlib import redirect_stdout
from datetime import datetime, timezone

from notification_schedule import run_scheduled_notifications
try:
    from tests.test_notification_schedule import _Db, _Doc, _MulticastResponse
except ImportError:  # unittest discover -s tests
    from test_notification_schedule import _Db, _Doc, _MulticastResponse


def _utc(*parts) -> datetime:
    return datetime(*parts, tzinfo=timezone.utc)


TICK = _utc(2026, 12, 25, 13, 30)
FUTURE = _utc(2026, 12, 25, 13, 45)


def _pending(**overrides) -> dict:
    row = {
        'AuthId': 'auth-admin',
        'ScheduleId': 's1',
        'PostId': 'post-811',
        'Title': 'Sunday Worship',
        'Body': 'Gather at the hall\nComing up · Sun, Dec 27 · 10:00',
        'SendAt': TICK,
        'Status': 'pending',
    }
    row.update(overrides)
    return row


class ScheduleCheckTests(unittest.TestCase):
    def test_due_check_sends_only_to_that_admin_and_leaves_reminder_stamps(self):
        db = _Db(
            schedules=[
                _Doc('s1', {
                    'Enabled': True,
                    'PostTagId': 'tag-sun',
                    'Location': 'Belfast',
                    'TimingKind': 'morning_of',
                    'ClockTime': '09:00',
                    'LastSentPostId': '723',
                }),
            ],
            events=[
                _Doc('post-811', {
                    'Title': 'Sunday Worship',
                    'Location': 'Belfast',
                    'TagIDs': ['tag-sun'],
                    'EventDate': _utc(2026, 12, 27, 10),
                    'Media': [{'type': 'img', 'src': 'https://cdn.example/cover.jpg'}],
                }),
            ],
            web_topics={'Belfast': ['location-web-token']},
            checks=[_Doc('c1', _pending())],
            device_tokens={'auth-admin': ['native-token']},
            web_tokens={
                'entries': {
                    'admin-web-token': {'authId': 'auth-admin'},
                    'other-web-token': {'authId': 'someone-else'},
                },
            },
        )
        topics = []
        multicasts = []

        def send_topic(message):
            topics.append(message)

        def send_multicast(message):
            multicasts.append(message)
            return _MulticastResponse(success_count=len(message.tokens))

        stdout = io.StringIO()
        with redirect_stdout(stdout):
            run_scheduled_notifications(
                db,
                now=TICK,
                send=send_topic,
                send_multicast=send_multicast,
            )

        self.assertEqual(topics, [])
        self.assertEqual(len(multicasts), 1)
        self.assertEqual(
            sorted(multicasts[0].tokens),
            ['admin-web-token', 'native-token'],
        )
        self.assertEqual(multicasts[0].notification.title, 'Sunday Worship')
        self.assertEqual(multicasts[0].data['PostID'], 'post-811')
        self.assertEqual(db.schedules.updates, [])
        self.assertEqual(db.checks.updates[0][0], 'c1')
        self.assertEqual(db.checks.updates[0][1]['Status'], 'sent')
        self.assertEqual(db.checks.updates[0][1]['LastError'], '')
        self.assertIn(
            'dispatch_scheduled_notifications schedules=1 events=1 due=0 checks=1',
            stdout.getvalue(),
        )

    def test_future_check_waits_for_its_tick(self):
        db = _Db(
            schedules=[],
            events=[],
            checks=[_Doc('c1', _pending(SendAt=FUTURE))],
            device_tokens={'auth-admin': ['native-token']},
        )
        multicasts = []
        run_scheduled_notifications(
            db,
            now=TICK,
            send=lambda _msg: None,
            send_multicast=lambda message: multicasts.append(message),
        )
        self.assertEqual(multicasts, [])
        self.assertEqual(db.checks.updates, [])

    def test_missing_tokens_stamps_failed(self):
        db = _Db(
            schedules=[],
            events=[],
            checks=[_Doc('c1', _pending())],
            device_tokens={},
            web_tokens={'entries': {}},
        )
        run_scheduled_notifications(
            db,
            now=TICK,
            send=lambda _msg: None,
            send_multicast=lambda _msg: (_ for _ in ()).throw(
                AssertionError('must not send')
            ),
        )
        fields = db.checks.updates[0][1]
        self.assertEqual(fields['Status'], 'failed')
        self.assertIn('No device tokens', fields['LastError'])
        self.assertEqual(fields['SentAt'], TICK)

    def test_quiet_tick_still_prints_the_summary(self):
        db = _Db(schedules=[], events=[])
        stdout = io.StringIO()
        with redirect_stdout(stdout):
            run_scheduled_notifications(db, now=TICK, send=lambda _msg: None)
        self.assertIn(
            'dispatch_scheduled_notifications schedules=0 events=0 due=0 checks=0',
            stdout.getvalue(),
        )


if __name__ == '__main__':
    unittest.main()
