import unittest
from datetime import date, datetime, timezone
from unittest.mock import MagicMock

from firebase_functions import https_fn

from devotional_plan import (
    add_days,
    fill_missing_days,
    london_today,
    next_chapter,
    note_reader_auth_ids,
    opt_in_devotional_impl,
    parse_chapter,
    rebase_devotional_plan_impl,
    refresh_devotional_note_readers_impl,
    set_devotional_plan_start_impl,
    sync_note_readers_from_roster_change,
)


class _Snap:
    def __init__(self, data=None, doc_id=''):
        self._data = data
        self.id = doc_id
        self.exists = data is not None

    def to_dict(self):
        return None if self._data is None else dict(self._data)


class _Doc:
    def __init__(self, store, key):
        self._store = store
        self._key = key

    def get(self):
        return _Snap(self._store.get(self._key), self._key.split('/')[-1])

    def set(self, data, merge=False):
        if merge and self._key in self._store:
            current = dict(self._store[self._key])
            current.update(data)
            self._store[self._key] = current
        else:
            self._store[self._key] = dict(data)

    def collection(self, name):
        return _Collection(self._store, f'{self._key}/{name}')


class _Collection:
    def __init__(self, store, prefix):
        self._store = store
        self._prefix = prefix

    def document(self, doc_id):
        return _Doc(self._store, f'{self._prefix}/{doc_id}')

    def stream(self):
        prefix = f'{self._prefix}/'
        seen = set()
        for key in list(self._store):
            if not key.startswith(prefix):
                continue
            rest = key[len(prefix):]
            if '/' in rest:
                continue
            if rest in seen:
                continue
            seen.add(rest)
            yield _Snap(self._store[key], rest)

    def where(self, field, op, value):
        return _Query(self, field, value)

    def limit(self, _count):
        return self


class _Query:
    def __init__(self, collection, field, value):
        self._collection = collection
        self._field = field
        self._value = value

    def limit(self, _count):
        return self

    def stream(self):
        for snap in self._collection.stream():
            data = snap.to_dict() or {}
            if data.get(self._field) == self._value:
                yield snap


class FakeDB:
    def __init__(self):
        self.store = {}

    def collection(self, name):
        return _Collection(self.store, name)


def _admin_req(data=None):
    req = MagicMock()
    req.auth = MagicMock()
    req.auth.uid = 'admin-auth'
    req.data = data or {}
    return req


class DevotionalPlanTests(unittest.TestCase):
    def test_next_chapter_and_wrap(self):
        self.assertEqual(next_chapter(42, 13), (42, 14))
        self.assertEqual(next_chapter(42, 21), (43, 1))
        self.assertEqual(next_chapter(65, 22), (0, 1))
        self.assertEqual(add_days(42, 13, 2), (42, 15))
        self.assertIsNone(parse_chapter(42, 22))

    def test_london_today_uses_the_named_timezone(self):
        winter = datetime(2026, 1, 15, 23, 30, tzinfo=timezone.utc)
        summer = datetime(2026, 7, 15, 23, 30, tzinfo=timezone.utc)
        self.assertEqual(london_today(winter), date(2026, 1, 15))
        self.assertEqual(london_today(summer), date(2026, 7, 16))

    def test_fill_writes_from_the_start_through_today(self):
        db = FakeDB()
        db.store['devotional_plan/church'] = {
            'StartBookIndex': 42,
            'StartChapter': 13,
            'StartDate': '2026-12-25',
        }
        result = fill_missing_days(db, today=date(2026, 12, 27))
        self.assertEqual(result['written'], 3)
        self.assertEqual(db.store['devotional_days/2026-12-25']['Chapter'], 13)
        self.assertEqual(db.store['devotional_days/2026-12-26']['Chapter'], 14)
        self.assertEqual(db.store['devotional_days/2026-12-27']['Chapter'], 15)
        again = fill_missing_days(db, today=date(2026, 12, 27))
        self.assertEqual(again['written'], 0)

    def test_rebase_keeps_past_days_and_rewrites_today(self):
        db = FakeDB()
        db.store['everyone/admin-auth'] = {'isAreaAdmin': True}
        db.store['devotional_plan/church'] = {
            'StartBookIndex': 42,
            'StartChapter': 1,
            'StartDate': '2026-12-25',
        }
        fill_missing_days(db, today=date(2026, 12, 27))
        result = rebase_devotional_plan_impl(
            db,
            _admin_req({'BookIndex': 42, 'Chapter': 13}),
            now=datetime(2026, 12, 27, 12, tzinfo=timezone.utc),
        )
        self.assertTrue(result['rebased'])
        self.assertEqual(db.store['devotional_days/2026-12-25']['Chapter'], 1)
        self.assertEqual(db.store['devotional_days/2026-12-26']['Chapter'], 2)
        self.assertEqual(db.store['devotional_days/2026-12-27']['Chapter'], 13)

    def test_set_start_rejects_a_second_start(self):
        db = FakeDB()
        db.store['everyone/admin-auth'] = {'isAreaAdmin': True}
        set_devotional_plan_start_impl(
            db,
            _admin_req({
                'StartBookIndex': 0,
                'StartChapter': 1,
                'StartDate': '2026-12-27',
            }),
            now=datetime(2026, 12, 27, 12, tzinfo=timezone.utc),
        )
        with self.assertRaises(https_fn.HttpsError):
            set_devotional_plan_start_impl(
                db,
                _admin_req({
                    'StartBookIndex': 42,
                    'StartChapter': 13,
                    'StartDate': '2026-12-27',
                }),
                now=datetime(2026, 12, 27, 12, tzinfo=timezone.utc),
            )

    def test_opt_in_requires_a_cell_group_unless_leader(self):
        db = FakeDB()
        db.store['users/u1'] = {
            'AuthID': 'auth-1',
            'IsPlaceholder': False,
            'Status': 'active',
            'IsLeader': False,
            'IsAreaAdmin': False,
        }
        req = MagicMock()
        req.auth = MagicMock()
        req.auth.uid = 'auth-1'
        req.data = {}
        with self.assertRaises(https_fn.HttpsError):
            opt_in_devotional_impl(db, req)
        db.store['users/u1']['IsLeader'] = True
        result = opt_in_devotional_impl(db, req)
        self.assertTrue(result['optedIn'])
        self.assertEqual(db.store['devotional_members/u1']['AuthID'], 'auth-1')
        self.assertEqual(
            db.store['devotional_members/u1']['NoteReaderAuthIds'],
            [],
        )

    def test_note_readers_follow_current_listed_leaders(self):
        db = FakeDB()
        db.store['users/u1'] = {
            'AuthID': 'auth-1',
            'IsPlaceholder': False,
            'Status': 'active',
        }
        db.store['users/lead-1'] = {
            'AuthID': 'auth-lead',
            'IsPlaceholder': False,
            'Status': 'active',
        }
        db.store['cell_groups/cg-1'] = {
            'Status': 'active',
            'LeaderUserIds': ['lead-1'],
            'LeaderAuthIds': ['auth-lead'],
        }
        db.store['cell_groups/cg-1/supplemental/roster'] = {
            'Members': [
                {'UserId': 'u1', 'Status': 'active'},
            ],
        }
        db.store['devotional_members/u1'] = {
            'UserId': 'u1',
            'AuthID': 'auth-1',
        }
        self.assertEqual(note_reader_auth_ids(db, 'u1'), ['auth-lead'])
        db.store['cell_groups/cg-1/supplemental/roster'] = {
            'Members': [
                {'UserId': 'u1', 'Status': 'inactive'},
            ],
        }
        sync_note_readers_from_roster_change(
            db,
            'cg-1',
            {'Members': [{'UserId': 'u1', 'Status': 'active'}]},
            {'Members': [{'UserId': 'u1', 'Status': 'inactive'}]},
        )
        self.assertEqual(
            db.store['devotional_members/u1']['NoteReaderAuthIds'],
            [],
        )

    def test_refresh_note_readers_requires_listed_leader_or_admin(self):
        db = FakeDB()
        db.store['users/u1'] = {
            'AuthID': 'auth-1',
            'IsPlaceholder': False,
            'Status': 'active',
        }
        db.store['users/lead-1'] = {
            'AuthID': 'auth-lead',
            'IsPlaceholder': False,
            'Status': 'active',
        }
        db.store['users/other'] = {
            'AuthID': 'auth-other',
            'IsPlaceholder': False,
            'Status': 'active',
        }
        db.store['cell_groups/cg-1'] = {
            'Status': 'active',
            'LeaderUserIds': ['lead-1'],
            'LeaderAuthIds': ['auth-lead'],
        }
        db.store['cell_groups/cg-1/supplemental/roster'] = {
            'Members': [{'UserId': 'u1', 'Status': 'active'}],
        }
        db.store['devotional_members/u1'] = {
            'UserId': 'u1',
            'AuthID': 'auth-1',
        }
        other = MagicMock()
        other.auth = MagicMock()
        other.auth.uid = 'auth-other'
        other.data = {'UserId': 'u1'}
        with self.assertRaises(https_fn.HttpsError):
            refresh_devotional_note_readers_impl(db, other)
        leader = MagicMock()
        leader.auth = MagicMock()
        leader.auth.uid = 'auth-lead'
        leader.data = {'UserId': 'u1'}
        result = refresh_devotional_note_readers_impl(db, leader)
        self.assertEqual(result['written'], 1)
        self.assertEqual(
            db.store['devotional_members/u1']['NoteReaderAuthIds'],
            ['auth-lead'],
        )


if __name__ == '__main__':
    unittest.main()
