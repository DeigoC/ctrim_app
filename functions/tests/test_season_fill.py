import unittest
from datetime import date, datetime, timezone
from unittest.mock import MagicMock, patch

from season_fill import dates_for_line, dates_to_create
from season_post_writer import build_dated_post
from season_programme_fill import (
    fill_season_programme_now_impl,
    run_season_programme_fill,
)


def _utc(*parts) -> datetime:
    return datetime(*parts, tzinfo=timezone.utc)


class SeasonFillTests(unittest.TestCase):
    def test_includes_today_when_it_is_the_weekday(self):
        # Sunday 4 Jan 2026. Horizon 4 ends Saturday 31 Jan.
        dates = dates_to_create(
            days_of_week=[7],
            horizon_weeks=4,
            season_start=date(2026, 1, 1),
            season_end=date(2026, 3, 31),
            today=date(2026, 1, 4),
        )
        self.assertEqual(dates, [
            date(2026, 1, 4),
            date(2026, 1, 11),
            date(2026, 1, 18),
            date(2026, 1, 25),
        ])

    def test_four_sundays_when_today_is_monday(self):
        dates = dates_to_create(
            days_of_week=[7],
            horizon_weeks=4,
            season_start=date(2026, 1, 1),
            season_end=date(2026, 3, 31),
            today=date(2026, 1, 5),
        )
        self.assertEqual(dates, [
            date(2026, 1, 11),
            date(2026, 1, 18),
            date(2026, 1, 25),
            date(2026, 2, 1),
        ])

    def test_stops_at_season_end_and_skips_existing(self):
        dates = dates_to_create(
            days_of_week=[7],
            horizon_weeks=2,
            season_start=date(2026, 1, 1),
            season_end=date(2026, 1, 12),
            today=date(2026, 1, 4),
            existing_dates=[date(2026, 1, 4)],
        )
        self.assertEqual(dates, [date(2026, 1, 11)])

    def test_disabled_line_creates_nothing(self):
        dates = dates_for_line(
            {
                'Enabled': False,
                'DayTemplateId': 'template',
                'EventTypePostId': 'parent',
                'DaysOfWeek': [7],
                'HorizonWeeks': 4,
            },
            season_start=date(2026, 1, 1),
            season_end=date(2026, 3, 31),
            today=date(2026, 1, 4),
        )
        self.assertEqual(dates, [])


class _Snap:
    def __init__(self, doc_id, data, exists=True):
        self.id = doc_id
        self._data = None if data is None else dict(data)
        self.exists = exists

    def to_dict(self):
        if not self.exists or self._data is None:
            return None
        return dict(self._data)


class _Query:
    def __init__(self, db, prefix, field=None, op=None, value=None):
        self.db = db
        self.prefix = prefix
        self.field = field
        self.op = op
        self.value = value

    def stream(self):
        docs = []
        for path, data in self.db.docs.items():
            if len(path) != len(self.prefix) + 1:
                continue
            if path[:len(self.prefix)] != self.prefix:
                continue
            if self.op == '>=' and str(data.get(self.field) or '') < str(self.value):
                continue
            docs.append(_Snap(path[-1], data))
        return iter(docs)


class _Doc:
    def __init__(self, db, path):
        self.db = db
        self.path = path

    def get(self):
        data = self.db.docs.get(self.path)
        if data is None:
            return _Snap(self.path[-1], {}, exists=False)
        return _Snap(self.path[-1], data)

    def set(self, data, merge=False):
        if merge and self.path in self.db.docs:
            stored = self.db.docs[self.path]
            stored.update(data)
        else:
            self.db.docs[self.path] = dict(data)

    def update(self, fields):
        stored = self.db.docs.setdefault(self.path, {})
        stored.update(fields)

    def collection(self, name):
        return _Col(self.db, self.path + (name,))


class _Col:
    def __init__(self, db, path):
        self.db = db
        self.path = path

    def document(self, doc_id):
        return _Doc(self.db, self.path + (doc_id,))

    def where(self, field, op, value):
        return _Query(self.db, self.path, field, op, value)


class _Db:
    def __init__(self):
        self.docs = {}

    def collection(self, name):
        return _Col(self, (name,))


class DatedPostTests(unittest.TestCase):
    def test_copies_the_first_preset_onto_the_line_tag(self):
        db = _Db()
        db.docs[('users', 'speaker')] = {
            'Forename': 'Ada',
            'Surname': 'Lovelace',
            'ImgSrc': 'ada.png',
        }
        template = {
            'Title': 'Sunday',
            'Subtitles': ['Morning'],
            'Location': 'Belfast',
            'Body': '[{"insert":"Hello\\n"}]',
            'Contributors': ['leader', 'admin'],
            'Topics': ['belfast'],
            'LeadSpeakerUIDs': ['speaker'],
            'BodyMediaPool': [{
                'src': 'https://example.com/cover.jpg',
                'type': 'img',
                'title': 'Cover',
            }],
            'Address': 'Hall',
            'MapLink': 'https://maps.example',
            'AllDay': False,
            'Online': False,
            'SchedulePresets': [{
                'startTime': _utc(2026, 1, 4, 11, 0),
                'finishTime': _utc(2026, 1, 4, 12, 30),
                'roles': [{
                    'uids': ['leader'],
                    'title': 'Welcome',
                    'detail': '',
                    'start': _utc(2026, 1, 4, 11, 5),
                    'end': _utc(2026, 1, 4, 11, 15),
                    'for_guests': True,
                    'tagIDs': ['welcome'],
                }],
            }],
            'ExpectedAttendancePresets': [{
                'userIds': ['expected-1'],
            }],
        }
        docs = build_dated_post(
            db,
            template=template,
            post_id='99',
            post_tag_id='tag-sun',
            parent_id='event-type',
            author_user_id='admin',
            day=date(2026, 1, 11),
            now=_utc(2026, 1, 5, 6, 15),
        )
        self.assertEqual(docs['head']['TagIDs'], ['tag-sun'])
        self.assertEqual(docs['head']['Title'], 'Sunday')
        self.assertEqual(docs['head']['Subtitle'], 'Morning')
        self.assertEqual(docs['head']['CellGroupIDs'], [])
        self.assertEqual(docs['head']['Media'][0]['src'], 'https://example.com/cover.jpg')
        self.assertEqual(docs['head']['LeadSpeakerName'], 'Ada Lovelace')
        self.assertEqual(docs['head']['EventDate'], _utc(2026, 1, 11, 11, 0))
        self.assertEqual(docs['program']['FinishTime'], _utc(2026, 1, 11, 12, 30))
        self.assertEqual(docs['program']['Roles'][0]['start'], _utc(2026, 1, 11, 11, 5))
        self.assertEqual(docs['metadata']['ParentID'], 'event-type')
        self.assertEqual(docs['metadata']['AuthorUID'], 'admin')
        self.assertEqual(docs['metadata']['ContributorUIDs'], ['leader'])
        self.assertEqual(docs['attendance']['expectedUserIds'], ['expected-1'])
        self.assertFalse(docs['metadata']['IsPeriodParent'])


class FillRunTests(unittest.TestCase):
    def test_creates_a_missing_sunday_and_skips_it_next_time(self):
        db = _Db()
        db.docs[('users', 'expected-1')] = {'Forename': 'Sam', 'Surname': 'Lee'}
        db.docs[('post_templates', 'template-sun')] = {
            'Title': 'Sunday',
            'Location': 'Belfast',
            'StartTime': _utc(2026, 1, 4, 11, 0),
            'ExpectedAttendeeUserIDs': ['expected-1'],
            'Roles': [],
        }
        db.docs[('events', 'event-type', 'supplemental', 'metadata')] = {
            'ChildrenIDs': [],
        }
        db.docs[('season_programmes', 'season-1')] = {
            'Location': 'Belfast',
            'LocationId': 'loc',
            'StartDate': '2026-01-01',
            'EndDate': '2026-03-31',
            'MaintainerUserId': 'admin',
            'Lines': [{
                'Enabled': True,
                'PostTagId': 'tag-sun',
                'DayTemplateId': 'template-sun',
                'EventTypePostId': 'event-type',
                'DaysOfWeek': [7],
                'HorizonWeeks': 1,
            }],
        }
        ids = iter(['501'])
        first = run_season_programme_fill(
            db,
            now=_utc(2026, 1, 4, 6, 15),
            allocate_id=lambda: next(ids),
        )
        self.assertEqual(first['posts'], 1)
        head = db.docs[('events', '501')]
        self.assertEqual(head['TagIDs'], ['tag-sun'])
        self.assertEqual(head['EventDate'], _utc(2026, 1, 4, 11, 0))
        children = db.docs[('events', 'event-type', 'supplemental', 'metadata')]['ChildrenIDs']
        self.assertEqual(children, ['501'])
        self.assertIsNone(db.docs[('season_programmes', 'season-1')]['LastError'])
        roles = db.docs[('users', 'expected-1', 'supplemental', 'roles')]['roles']
        self.assertTrue(any(role.get('postID') == '501' for role in roles))

        second = run_season_programme_fill(
            db,
            now=_utc(2026, 1, 4, 6, 15),
            allocate_id=lambda: next(ids),
        )
        self.assertEqual(second['posts'], 0)

    def test_on_demand_fill_can_limit_to_one_line(self):
        db = _Db()
        db.docs[('users', 'expected-1')] = {'Forename': 'Sam', 'Surname': 'Lee'}
        db.docs[('post_templates', 'template-sun')] = {
            'Title': 'Sunday',
            'Location': 'Belfast',
            'StartTime': _utc(2026, 1, 4, 11, 0),
            'ExpectedAttendeeUserIDs': ['expected-1'],
            'Roles': [],
        }
        db.docs[('post_templates', 'template-mid')] = {
            'Title': 'Midweek',
            'Location': 'Belfast',
            'StartTime': _utc(2026, 1, 7, 19, 30),
            'ExpectedAttendeeUserIDs': ['expected-1'],
            'Roles': [],
        }
        db.docs[('events', 'event-sun', 'supplemental', 'metadata')] = {
            'ChildrenIDs': [],
        }
        db.docs[('events', 'event-mid', 'supplemental', 'metadata')] = {
            'ChildrenIDs': [],
        }
        db.docs[('season_programmes', 'season-1')] = {
            'Location': 'Belfast',
            'LocationId': 'loc',
            'StartDate': '2026-01-01',
            'EndDate': '2026-03-31',
            'MaintainerUserId': 'admin',
            'Lines': [
                {
                    'Enabled': True,
                    'PostTagId': 'tag-sun',
                    'DayTemplateId': 'template-sun',
                    'EventTypePostId': 'event-sun',
                    'DaysOfWeek': [7],
                    'HorizonWeeks': 1,
                },
                {
                    'Enabled': True,
                    'PostTagId': 'tag-mid',
                    'DayTemplateId': 'template-mid',
                    'EventTypePostId': 'event-mid',
                    'DaysOfWeek': [3],
                    'HorizonWeeks': 1,
                },
            ],
        }
        db.docs[('season_programmes', 'season-2')] = {
            'Location': 'Belfast',
            'LocationId': 'loc',
            'StartDate': '2026-01-01',
            'EndDate': '2026-03-31',
            'MaintainerUserId': 'admin',
            'Lines': [{
                'Enabled': True,
                'PostTagId': 'tag-sun',
                'DayTemplateId': 'template-sun',
                'EventTypePostId': 'event-sun',
                'DaysOfWeek': [7],
                'HorizonWeeks': 1,
            }],
        }
        ids = iter(['601', '602', '603'])
        filled = run_season_programme_fill(
            db,
            now=_utc(2026, 1, 4, 10, 0),
            allocate_id=lambda: next(ids),
            season_id='season-1',
            post_tag_id='tag-mid',
        )
        self.assertEqual(filled['posts'], 1)
        self.assertTrue(filled['lineFound'])
        self.assertIn(('events', '601'), db.docs)
        self.assertEqual(db.docs[('events', '601')]['TagIDs'], ['tag-mid'])
        self.assertEqual(
            db.docs[('events', 'event-sun', 'supplemental', 'metadata')]['ChildrenIDs'],
            [],
        )
        self.assertEqual(
            db.docs[('events', 'event-mid', 'supplemental', 'metadata')]['ChildrenIDs'],
            ['601'],
        )
        self.assertNotIn('LastFillAt', db.docs[('season_programmes', 'season-2')])

        missing = run_season_programme_fill(
            db,
            now=_utc(2026, 1, 4, 10, 0),
            season_id='no-such-season',
        )
        self.assertTrue(missing['missing'])

        again = run_season_programme_fill(
            db,
            now=_utc(2026, 1, 4, 10, 0),
            allocate_id=lambda: next(ids),
            season_id='season-1',
            post_tag_id='tag-mid',
        )
        self.assertEqual(again['posts'], 0)

    def test_line_fill_of_an_ended_season_is_zero_posts_not_missing_line(self):
        db = _Db()
        db.docs[('season_programmes', 'season-old')] = {
            'Location': 'Belfast',
            'LocationId': 'loc',
            'StartDate': '2025-01-01',
            'EndDate': '2025-03-31',
            'MaintainerUserId': 'admin',
            'Lines': [{
                'Enabled': True,
                'PostTagId': 'tag-sun',
                'DayTemplateId': 'template-sun',
                'EventTypePostId': 'event-type',
                'DaysOfWeek': [7],
                'HorizonWeeks': 4,
            }],
        }
        filled = run_season_programme_fill(
            db,
            now=_utc(2026, 1, 4, 10, 0),
            season_id='season-old',
            post_tag_id='tag-sun',
        )
        self.assertEqual(filled['posts'], 0)
        self.assertFalse(filled['missing'])
        self.assertTrue(filled['lineFound'])
        self.assertIsNone(filled['lastError'])
        self.assertNotIn('LastFillAt', db.docs[('season_programmes', 'season-old')])

        missing_line = run_season_programme_fill(
            db,
            now=_utc(2026, 1, 4, 10, 0),
            season_id='season-old',
            post_tag_id='tag-missing',
        )
        self.assertFalse(missing_line['lineFound'])


class FillNowCallableTests(unittest.TestCase):
    def _req(self, **data):
        req = MagicMock()
        req.auth.uid = 'admin-auth'
        req.data = data
        return req

    def test_requires_area_admin(self):
        db = _Db()
        db.docs[('everyone', 'admin-auth')] = {'isUser': True}
        with self.assertRaises(Exception) as ctx:
            fill_season_programme_now_impl(
                db,
                self._req(SeasonID='season-1'),
            )
        message = getattr(ctx.exception, 'message', None) or str(ctx.exception)
        self.assertIn('Area admin', message)

    def test_fills_the_named_season_for_an_area_admin(self):
        db = _Db()
        db.docs[('everyone', 'admin-auth')] = {'isAreaAdmin': True}
        db.docs[('users', 'expected-1')] = {'Forename': 'Sam', 'Surname': 'Lee'}
        db.docs[('post_templates', 'template-sun')] = {
            'Title': 'Sunday',
            'Location': 'Belfast',
            'StartTime': _utc(2026, 1, 4, 11, 0),
            'ExpectedAttendeeUserIDs': ['expected-1'],
            'Roles': [],
        }
        db.docs[('events', 'event-type', 'supplemental', 'metadata')] = {
            'ChildrenIDs': [],
        }
        db.docs[('season_programmes', 'season-1')] = {
            'Location': 'Belfast',
            'LocationId': 'loc',
            'StartDate': '2026-01-01',
            'EndDate': '2026-03-31',
            'MaintainerUserId': 'admin',
            'Lines': [{
                'Enabled': True,
                'PostTagId': 'tag-sun',
                'DayTemplateId': 'template-sun',
                'EventTypePostId': 'event-type',
                'DaysOfWeek': [7],
                'HorizonWeeks': 1,
            }],
        }
        with patch(
            'season_programme_fill.allocate_event_id',
            return_value='701',
        ):
            result = fill_season_programme_now_impl(
                db,
                self._req(SeasonID='season-1'),
                now=_utc(2026, 1, 4, 10, 0),
            )
        self.assertEqual(result['posts'], 1)
        self.assertEqual(result['seasons'], 1)
        self.assertIsNone(db.docs[('season_programmes', 'season-1')]['LastError'])
        self.assertEqual(db.docs[('events', '701')]['TagIDs'], ['tag-sun'])

    def test_ended_season_line_fill_succeeds_with_zero_posts(self):
        db = _Db()
        db.docs[('everyone', 'admin-auth')] = {'isAreaAdmin': True}
        db.docs[('season_programmes', 'season-old')] = {
            'Location': 'Belfast',
            'LocationId': 'loc',
            'StartDate': '2025-01-01',
            'EndDate': '2025-03-31',
            'MaintainerUserId': 'admin',
            'Lines': [{
                'Enabled': True,
                'PostTagId': 'tag-sun',
                'DayTemplateId': 'template-sun',
                'EventTypePostId': 'event-type',
                'DaysOfWeek': [7],
                'HorizonWeeks': 4,
            }],
        }
        result = fill_season_programme_now_impl(
            db,
            self._req(SeasonID='season-old', PostTagId='tag-sun'),
            now=_utc(2026, 1, 4, 10, 0),
        )
        self.assertEqual(result['posts'], 0)
        self.assertEqual(result['seasons'], 0)

    def test_raises_when_the_fill_writes_a_last_error(self):
        db = _Db()
        db.docs[('everyone', 'admin-auth')] = {'isAreaAdmin': True}
        db.docs[('events', 'event-type', 'supplemental', 'metadata')] = {
            'ChildrenIDs': [],
        }
        db.docs[('season_programmes', 'season-1')] = {
            'Location': 'Belfast',
            'LocationId': 'loc',
            'StartDate': '2026-01-01',
            'EndDate': '2026-03-31',
            'MaintainerUserId': 'admin',
            'Lines': [{
                'Enabled': True,
                'PostTagId': 'tag-sun',
                'DayTemplateId': 'missing-template',
                'EventTypePostId': 'event-type',
                'DaysOfWeek': [7],
                'HorizonWeeks': 1,
            }],
        }
        with self.assertRaises(Exception) as ctx:
            fill_season_programme_now_impl(
                db,
                self._req(SeasonID='season-1'),
                now=_utc(2026, 1, 4, 10, 0),
            )
        message = getattr(ctx.exception, 'message', None) or str(ctx.exception)
        self.assertIn('Missing template', message)
        self.assertIn(
            'Missing template missing-template',
            db.docs[('season_programmes', 'season-1')]['LastError'],
        )


if __name__ == '__main__':
    unittest.main()
