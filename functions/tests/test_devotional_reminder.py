"""Personal devotionals reminders ride the 15-minute tick and skip submitted days."""

import unittest
from datetime import datetime, timezone
from unittest.mock import MagicMock

from firebase_functions import https_fn

from devotional_plan import set_devotional_reminder_impl
from devotional_reminder import (
    reminder_copy,
    reminder_due,
    reminder_payload,
    run_devotional_reminders,
)
from fcm_payload import web_click_link

try:
    from tests.test_devotional_plan import FakeDB
except ImportError:  # unittest discover -s tests
    from test_devotional_plan import FakeDB


def _utc(*parts) -> datetime:
    return datetime(*parts, tzinfo=timezone.utc)


class _SendResponse:
    def __init__(self, success=True):
        self.success = success
        self.exception = None


class _MulticastResponse:
    def __init__(self, count):
        self.success_count = count
        self.failure_count = 0
        self.responses = [_SendResponse() for _ in range(count)]


def _member_req(data):
    req = MagicMock()
    req.auth = MagicMock()
    req.auth.uid = 'auth-1'
    req.data = data
    return req


def _seed(db: FakeDB, *, submitted=False, enabled=True, time='07:00'):
    db.store['users/u1'] = {
        'AuthID': 'auth-1',
        'IsPlaceholder': False,
        'Status': 'active',
    }
    db.store['devotional_members/u1'] = {
        'UserId': 'u1',
        'AuthID': 'auth-1',
        'ReminderEnabled': enabled,
        'ReminderTime': time,
    }
    db.store['devotional_days/2026-12-27'] = {
        'BookIndex': 42,
        'Chapter': 13,
        'BookName': 'John',
    }
    db.store['everyone/auth-1/supplemental/device_tokens'] = {
        'device_tokens': {'tok-1': 'ios'},
    }
    if submitted:
        db.store['devotional_members/u1/progress/2026-12-27'] = {
            'Date': '2026-12-27',
            'SubmittedAt': _utc(2026, 12, 27, 6, 0),
        }


class DevotionalReminderTests(unittest.TestCase):
    def test_payload_has_no_note_text_and_opens_today(self):
        payload = reminder_payload()
        self.assertEqual(payload, {'Devotional': '1'})
        self.assertNotIn('Body', payload)
        self.assertEqual(
            web_click_link(payload),
            'https://ctrim.org/personal/devotionals',
        )
        self.assertEqual(
            reminder_copy('John 13'),
            ('Devotionals', "Today's chapter is John 13."),
        )

    def test_due_after_the_london_clock_inside_the_lookback(self):
        member = {
            'ReminderEnabled': True,
            'ReminderTime': '07:00',
        }
        self.assertFalse(
            reminder_due(member, today='2026-12-27', now_utc=_utc(2026, 12, 27, 6, 45))
        )
        self.assertTrue(
            reminder_due(member, today='2026-12-27', now_utc=_utc(2026, 12, 27, 7, 0))
        )
        self.assertTrue(
            reminder_due(member, today='2026-12-27', now_utc=_utc(2026, 12, 27, 7, 45))
        )
        self.assertFalse(
            reminder_due(member, today='2026-12-27', now_utc=_utc(2026, 12, 27, 8, 0))
        )
        member['LastReminderDate'] = '2026-12-27'
        self.assertFalse(
            reminder_due(member, today='2026-12-27', now_utc=_utc(2026, 12, 27, 7, 15))
        )

    def test_sends_to_device_tokens_and_skips_a_submitted_day(self):
        db = FakeDB()
        _seed(db)
        sent = []

        def send(message):
            sent.append(message)
            return _MulticastResponse(len(message.tokens))

        result = run_devotional_reminders(
            db,
            now=_utc(2026, 12, 27, 7, 0),
            send_multicast=send,
        )
        self.assertEqual(result['sent'], 1)
        self.assertEqual(len(sent), 1)
        self.assertEqual(sent[0].data, {'Devotional': '1'})
        self.assertEqual(sent[0].notification.title, 'Devotionals')
        self.assertEqual(
            sent[0].notification.body,
            "Today's chapter is John 13.",
        )
        self.assertEqual(
            sent[0].webpush.fcm_options.link,
            'https://ctrim.org/personal/devotionals',
        )
        self.assertEqual(
            db.store['devotional_members/u1']['LastReminderStatus'],
            'sent',
        )

        skipped_db = FakeDB()
        _seed(skipped_db, submitted=True)
        skipped_sent = []
        skipped = run_devotional_reminders(
            skipped_db,
            now=_utc(2026, 12, 27, 7, 0),
            send_multicast=lambda message: skipped_sent.append(message),
        )
        self.assertEqual(skipped['skipped'], 1)
        self.assertEqual(skipped_sent, [])
        self.assertEqual(
            skipped_db.store['devotional_members/u1']['LastReminderStatus'],
            'skipped',
        )

    def test_does_not_read_journals(self):
        db = FakeDB()
        _seed(db)
        db.store['devotional_members/u1/journals/2026-12-27'] = {
            'Body': [{'insert': 'secret notes'}],
        }
        reads = []
        original_get = db.collection

        def tracking_collection(name):
            collection = original_get(name)
            original_document = collection.document

            def document(doc_id):
                doc = original_document(doc_id)
                original_doc_collection = doc.collection

                def nested(sub):
                    reads.append(sub)
                    return original_doc_collection(sub)

                doc.collection = nested
                return doc

            collection.document = document
            return collection

        db.collection = tracking_collection
        run_devotional_reminders(
            db,
            now=_utc(2026, 12, 27, 7, 0),
            send_multicast=lambda message: _MulticastResponse(len(message.tokens)),
        )
        self.assertIn('progress', reads)
        self.assertNotIn('journals', reads)

    def test_set_reminder_requires_opt_in_and_stores_the_clock(self):
        db = FakeDB()
        db.store['users/u1'] = {
            'AuthID': 'auth-1',
            'IsPlaceholder': False,
            'Status': 'active',
        }
        with self.assertRaises(https_fn.HttpsError):
            set_devotional_reminder_impl(
                db,
                _member_req({'ReminderEnabled': True, 'ReminderTime': '08:30'}),
            )
        db.store['devotional_members/u1'] = {
            'UserId': 'u1',
            'AuthID': 'auth-1',
        }
        result = set_devotional_reminder_impl(
            db,
            _member_req({'ReminderEnabled': True, 'ReminderTime': '8:30'}),
        )
        self.assertTrue(result['ReminderEnabled'])
        self.assertEqual(result['ReminderTime'], '08:30')
        self.assertEqual(
            db.store['devotional_members/u1']['ReminderTime'],
            '08:30',
        )
        with self.assertRaises(https_fn.HttpsError):
            set_devotional_reminder_impl(
                db,
                _member_req({'ReminderEnabled': True, 'ReminderTime': '25:00'}),
            )


if __name__ == '__main__':
    unittest.main()
