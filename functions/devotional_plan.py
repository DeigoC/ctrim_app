"""Church-wide daily chapter: start, rebase, and midnight advance.

The daily job and the area-admin callables share this writer.
"""

from __future__ import annotations

from datetime import date, datetime, timedelta, timezone
from typing import Any

from firebase_admin import firestore
from firebase_functions import https_fn

from notification_schedule import as_utc, london_wall

PLAN_COLLECTION = 'devotional_plan'
PLAN_DOC = 'church'
DAYS_COLLECTION = 'devotional_days'
MEMBERS_COLLECTION = 'devotional_members'
TIMEZONE = 'Europe/London'
CATCH_UP_DAYS = 400

# Protestant 66-book order. Keep in sync with lib/utility/devotional_bible.dart.
BOOKS: list[tuple[str, int]] = [
    ('Genesis', 50),
    ('Exodus', 40),
    ('Leviticus', 27),
    ('Numbers', 36),
    ('Deuteronomy', 34),
    ('Joshua', 24),
    ('Judges', 21),
    ('Ruth', 4),
    ('1 Samuel', 31),
    ('2 Samuel', 24),
    ('1 Kings', 22),
    ('2 Kings', 25),
    ('1 Chronicles', 29),
    ('2 Chronicles', 36),
    ('Ezra', 10),
    ('Nehemiah', 13),
    ('Esther', 10),
    ('Job', 42),
    ('Psalms', 150),
    ('Proverbs', 31),
    ('Ecclesiastes', 12),
    ('Song of Songs', 8),
    ('Isaiah', 66),
    ('Jeremiah', 52),
    ('Lamentations', 5),
    ('Ezekiel', 48),
    ('Daniel', 12),
    ('Hosea', 14),
    ('Joel', 3),
    ('Amos', 9),
    ('Obadiah', 1),
    ('Jonah', 4),
    ('Micah', 7),
    ('Nahum', 3),
    ('Habakkuk', 3),
    ('Zephaniah', 3),
    ('Haggai', 2),
    ('Zechariah', 14),
    ('Malachi', 4),
    ('Matthew', 28),
    ('Mark', 16),
    ('Luke', 24),
    ('John', 21),
    ('Acts', 28),
    ('Romans', 16),
    ('1 Corinthians', 16),
    ('2 Corinthians', 13),
    ('Galatians', 6),
    ('Ephesians', 6),
    ('Philippians', 4),
    ('Colossians', 4),
    ('1 Thessalonians', 5),
    ('2 Thessalonians', 3),
    ('1 Timothy', 6),
    ('2 Timothy', 4),
    ('Titus', 3),
    ('Philemon', 1),
    ('Hebrews', 13),
    ('James', 5),
    ('1 Peter', 5),
    ('2 Peter', 3),
    ('1 John', 5),
    ('2 John', 1),
    ('3 John', 1),
    ('Jude', 1),
    ('Revelation', 22),
]


def london_today(now: datetime) -> date:
    utc = as_utc(now)
    assert utc is not None
    return london_wall(utc).date()


def iso(day: date) -> str:
    return day.isoformat()


def parse_iso(raw: Any) -> date | None:
    text = str(raw or '').strip()
    if len(text) != 10:
        return None
    try:
        return datetime.strptime(text, '%Y-%m-%d').date()
    except ValueError:
        return None


def parse_chapter(book_index: Any, chapter: Any) -> tuple[int, int] | None:
    try:
        index = int(book_index)
        number = int(chapter)
    except (TypeError, ValueError):
        return None
    if index < 0 or index >= len(BOOKS):
        return None
    _name, count = BOOKS[index]
    if number < 1 or number > count:
        return None
    return index, number


def next_chapter(book_index: int, chapter: int) -> tuple[int, int]:
    parsed = parse_chapter(book_index, chapter)
    if parsed is None:
        return 0, 1
    index, number = parsed
    _name, count = BOOKS[index]
    if number < count:
        return index, number + 1
    nxt = index + 1
    if nxt >= len(BOOKS):
        return 0, 1
    return nxt, 1


def add_days(book_index: int, chapter: int, steps: int) -> tuple[int, int]:
    index, number = book_index, chapter
    for _ in range(max(0, steps)):
        index, number = next_chapter(index, number)
    return index, number


def book_name(book_index: int) -> str:
    if 0 <= book_index < len(BOOKS):
        return BOOKS[book_index][0]
    return ''


def _everyone_flags(db: Any, auth_uid: str) -> dict:
    doc = db.collection('everyone').document(auth_uid).get()
    if not doc.exists:
        return {}
    return doc.to_dict() or {}


def _is_area_or_global_admin(flags: dict) -> bool:
    return flags.get('isAreaAdmin') is True or flags.get('isAdmin') is True


def _require_auth(req: https_fn.CallableRequest) -> str:
    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            message='Authentication required',
        )
    return req.auth.uid


def _require_area_admin(db: Any, req: https_fn.CallableRequest) -> str:
    uid = _require_auth(req)
    if not _is_area_or_global_admin(_everyone_flags(db, uid)):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='Area admin required',
        )
    return uid


def _plan_ref(db: Any):
    return db.collection(PLAN_COLLECTION).document(PLAN_DOC)


def _day_ref(db: Any, day: date):
    return db.collection(DAYS_COLLECTION).document(iso(day))


def _read_plan(db: Any) -> dict | None:
    snap = _plan_ref(db).get()
    if not snap.exists:
        return None
    data = snap.to_dict() or {}
    if parse_chapter(data.get('StartBookIndex'), data.get('StartChapter')) is None:
        return None
    if parse_iso(data.get('StartDate')) is None:
        return None
    return data


def _read_day(db: Any, day: date) -> dict | None:
    snap = _day_ref(db, day).get()
    if not snap.exists:
        return None
    return snap.to_dict() or {}


def _write_day(db: Any, day: date, book_index: int, chapter: int) -> None:
    _day_ref(db, day).set({
        'Date': iso(day),
        'BookIndex': book_index,
        'Chapter': chapter,
        'BookName': book_name(book_index),
        'Timezone': TIMEZONE,
        'WrittenAt': firestore.SERVER_TIMESTAMP,
    })


def _chapter_for_missing_day(db: Any, day: date, plan: dict) -> tuple[int, int] | None:
    start = parse_iso(plan.get('StartDate'))
    start_chapter = parse_chapter(plan.get('StartBookIndex'), plan.get('StartChapter'))
    if start is None or start_chapter is None or day < start:
        return None
    cursor = day - timedelta(days=1)
    for _ in range(CATCH_UP_DAYS):
        previous = _read_day(db, cursor)
        if previous is not None:
            parsed = parse_chapter(previous.get('BookIndex'), previous.get('Chapter'))
            if parsed is not None:
                return next_chapter(*parsed)
        if cursor < start:
            break
        cursor -= timedelta(days=1)
    steps = (day - start).days
    return add_days(start_chapter[0], start_chapter[1], steps)


def fill_missing_days(db: Any, *, today: date) -> dict[str, Any]:
    plan = _read_plan(db)
    if plan is None:
        return {'written': 0, 'today': None, 'missingPlan': True}
    start = parse_iso(plan.get('StartDate'))
    assert start is not None
    if today < start:
        return {'written': 0, 'today': None, 'missingPlan': False}
    first = start
    earliest = today - timedelta(days=CATCH_UP_DAYS)
    if first < earliest:
        first = earliest
    written = 0
    cursor = first
    today_chapter = None
    while cursor <= today:
        existing = _read_day(db, cursor)
        if existing is None:
            chapter = _chapter_for_missing_day(db, cursor, plan)
            if chapter is not None:
                _write_day(db, cursor, chapter[0], chapter[1])
                written += 1
                existing = {
                    'BookIndex': chapter[0],
                    'Chapter': chapter[1],
                }
        if cursor == today and existing is not None:
            today_chapter = parse_chapter(
                existing.get('BookIndex'), existing.get('Chapter')
            )
        cursor += timedelta(days=1)
    if today_chapter is not None:
        _plan_ref(db).set({
            'CurrentBookIndex': today_chapter[0],
            'CurrentChapter': today_chapter[1],
            'CurrentDate': iso(today),
            'UpdatedAt': firestore.SERVER_TIMESTAMP,
        }, merge=True)
    return {
        'written': written,
        'today': None if today_chapter is None else {
            'Date': iso(today),
            'BookIndex': today_chapter[0],
            'Chapter': today_chapter[1],
            'BookName': book_name(today_chapter[0]),
        },
        'missingPlan': False,
    }


def run_devotional_plan_advance(db: Any, now: datetime | None = None) -> dict[str, Any]:
    instant = now or datetime.now(timezone.utc)
    return fill_missing_days(db, today=london_today(instant))


def set_devotional_plan_start_impl(
    db: Any,
    req: https_fn.CallableRequest,
    *,
    now: datetime | None = None,
) -> dict[str, Any]:
    _require_area_admin(db, req)
    data = req.data or {}
    chapter = parse_chapter(data.get('StartBookIndex'), data.get('StartChapter'))
    start = parse_iso(data.get('StartDate'))
    if chapter is None or start is None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message='Start book, chapter, and date are required',
        )
    existing = _read_plan(db)
    if existing is not None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message='The reading plan is already started. Rebase today instead.',
        )
    _plan_ref(db).set({
        'StartBookIndex': chapter[0],
        'StartChapter': chapter[1],
        'StartDate': iso(start),
        'Timezone': TIMEZONE,
        'CurrentBookIndex': chapter[0],
        'CurrentChapter': chapter[1],
        'CurrentDate': iso(start),
        'UpdatedAt': firestore.SERVER_TIMESTAMP,
    })
    instant = now or datetime.now(timezone.utc)
    result = fill_missing_days(db, today=london_today(instant))
    result['started'] = True
    return result


def rebase_devotional_plan_impl(
    db: Any,
    req: https_fn.CallableRequest,
    *,
    now: datetime | None = None,
) -> dict[str, Any]:
    _require_area_admin(db, req)
    data = req.data or {}
    chapter = parse_chapter(data.get('BookIndex'), data.get('Chapter'))
    if chapter is None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message='Book and chapter are required',
        )
    plan = _read_plan(db)
    if plan is None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message='Set the reading plan start first',
        )
    instant = now or datetime.now(timezone.utc)
    today = london_today(instant)
    start = parse_iso(plan.get('StartDate'))
    if start is not None and today < start:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message='The plan start date has not arrived yet',
        )
    fill_missing_days(db, today=today)
    _write_day(db, today, chapter[0], chapter[1])
    _plan_ref(db).set({
        'CurrentBookIndex': chapter[0],
        'CurrentChapter': chapter[1],
        'CurrentDate': iso(today),
        'UpdatedAt': firestore.SERVER_TIMESTAMP,
    }, merge=True)
    return {
        'rebased': True,
        'today': {
            'Date': iso(today),
            'BookIndex': chapter[0],
            'Chapter': chapter[1],
            'BookName': book_name(chapter[0]),
        },
    }


def advance_devotional_plan_now_impl(
    db: Any,
    req: https_fn.CallableRequest,
    *,
    now: datetime | None = None,
) -> dict[str, Any]:
    _require_area_admin(db, req)
    instant = now or datetime.now(timezone.utc)
    return fill_missing_days(db, today=london_today(instant))


def _user_for_auth(db: Any, auth_uid: str) -> tuple[str, dict] | None:
    matches = (
        db.collection('users')
        .where('AuthID', '==', auth_uid)
        .limit(1)
        .stream()
    )
    for doc in matches:
        return doc.id, doc.to_dict() or {}
    return None


def _profile_can_journal(data: dict) -> bool:
    auth_id = str(data.get('AuthID') or '').strip()
    if not auth_id:
        return False
    if data.get('IsPlaceholder') is True:
        return False
    status = str(data.get('Status') or 'active').strip() or 'active'
    return status == 'active'


def _is_leader_profile(data: dict) -> bool:
    return data.get('IsLeader') is True or data.get('IsAreaAdmin') is True


def _listed_leader_or_member(db: Any, user_id: str, auth_uid: str) -> tuple[bool, bool]:
    listed = False
    member = False
    for group in db.collection('cell_groups').stream():
        data = group.to_dict() or {}
        if str(data.get('Status') or 'active') == 'archived':
            continue
        leaders = data.get('LeaderUserIds') or []
        auths = data.get('LeaderAuthIds') or []
        if user_id in leaders or auth_uid in auths:
            listed = True
        roster = (
            db.collection('cell_groups')
            .document(group.id)
            .collection('supplemental')
            .document('roster')
            .get()
        )
        if not roster.exists:
            continue
        for row in (roster.to_dict() or {}).get('Members') or []:
            if not isinstance(row, dict):
                continue
            if str(row.get('UserId') or '').strip() != user_id:
                continue
            status = str(row.get('Status') or 'active').strip() or 'active'
            if status == 'active':
                member = True
                break
        if listed and member:
            break
    return listed, member


def _id_str(value: Any) -> str:
    if value is None:
        return ''
    return str(value).strip()


def _id_list(raw: Any) -> list[str]:
    if not isinstance(raw, list):
        return []
    ids: list[str] = []
    for item in raw:
        value = _id_str(item)
        if value and value not in ids:
            ids.append(value)
    return ids


def _group_archived(data: dict) -> bool:
    return str(data.get('Status') or 'active').strip() == 'archived'


def _roster_active_user_ids(db: Any, group_id: str) -> set[str]:
    roster = (
        db.collection('cell_groups')
        .document(group_id)
        .collection('supplemental')
        .document('roster')
        .get()
    )
    ids: set[str] = set()
    if not roster.exists:
        return ids
    for row in (roster.to_dict() or {}).get('Members') or []:
        if not isinstance(row, dict):
            continue
        user_id = _id_str(row.get('UserId'))
        if not user_id:
            continue
        status = str(row.get('Status') or 'active').strip() or 'active'
        if status == 'active':
            ids.add(user_id)
    return ids


def _user_belongs_to_group(
    db: Any,
    group_id: str,
    data: dict,
    user_id: str,
    auth_uid: str,
) -> bool:
    leaders = _id_list(data.get('LeaderUserIds'))
    auths = _id_list(data.get('LeaderAuthIds'))
    if user_id and user_id in leaders:
        return True
    if auth_uid and auth_uid in auths:
        return True
    return user_id in _roster_active_user_ids(db, group_id)


def note_reader_auth_ids(db: Any, user_id: str) -> list[str]:
    """Listed-leader AuthIDs of every current group this person belongs to."""
    user_id = _id_str(user_id)
    if not user_id:
        return []
    user_snap = db.collection('users').document(user_id).get()
    user_data = user_snap.to_dict() if user_snap.exists else {}
    auth_uid = _id_str((user_data or {}).get('AuthID'))
    readers: set[str] = set()
    for group in db.collection('cell_groups').stream():
        data = group.to_dict() or {}
        if _group_archived(data):
            continue
        if not _user_belongs_to_group(db, group.id, data, user_id, auth_uid):
            continue
        for auth_id in _id_list(data.get('LeaderAuthIds')):
            readers.add(auth_id)
    if auth_uid:
        readers.discard(auth_uid)
    return sorted(readers)


def sync_note_readers_for_user(db: Any, user_id: str) -> bool:
    user_id = _id_str(user_id)
    if not user_id:
        return False
    ref = db.collection(MEMBERS_COLLECTION).document(user_id)
    snap = ref.get()
    if not snap.exists:
        return False
    ref.set({'NoteReaderAuthIds': note_reader_auth_ids(db, user_id)}, merge=True)
    return True


def sync_note_readers_for_users(db: Any, user_ids: Any) -> int:
    written = 0
    seen: set[str] = set()
    for raw in user_ids or []:
        user_id = _id_str(raw)
        if not user_id or user_id in seen:
            continue
        seen.add(user_id)
        if sync_note_readers_for_user(db, user_id):
            written += 1
    return written


def user_ids_for_group_note_readers(
    db: Any,
    group_id: str,
    before: dict | None,
    after: dict | None,
) -> set[str]:
    ids: set[str] = set()
    for data in (before, after):
        if not data:
            continue
        ids.update(_id_list(data.get('LeaderUserIds')))
        ids.update(_roster_active_user_ids(db, group_id))
        for row in data.get('Members') or []:
            if isinstance(row, dict):
                user_id = _id_str(row.get('UserId'))
                if user_id:
                    ids.add(user_id)
    ids.update(_roster_active_user_ids(db, group_id))
    return ids


def sync_note_readers_from_group_change(
    db: Any,
    group_id: str,
    before: dict | None,
    after: dict | None,
) -> dict[str, Any]:
    ids = user_ids_for_group_note_readers(db, group_id, before, after)
    written = sync_note_readers_for_users(db, ids)
    return {'users': len(ids), 'written': written}


def sync_note_readers_from_roster_change(
    db: Any,
    group_id: str,
    before: dict | None,
    after: dict | None,
) -> dict[str, Any]:
    group_snap = db.collection('cell_groups').document(group_id).get()
    group_data = group_snap.to_dict() if group_snap.exists else {}
    return sync_note_readers_from_group_change(
        db,
        group_id,
        {**(before or {}), **(group_data or {})},
        {**(after or {}), **(group_data or {})},
    )


def _caller_is_listed_leader_of_user(
    db: Any,
    caller_id: str,
    caller_auth: str,
    target_id: str,
) -> bool:
    target_snap = db.collection('users').document(target_id).get()
    target_auth = ''
    if target_snap.exists:
        target_auth = _id_str((target_snap.to_dict() or {}).get('AuthID'))
    for group in db.collection('cell_groups').stream():
        data = group.to_dict() or {}
        if _group_archived(data):
            continue
        leaders = _id_list(data.get('LeaderUserIds'))
        auths = _id_list(data.get('LeaderAuthIds'))
        caller_leads = caller_id in leaders or (
            caller_auth and caller_auth in auths
        )
        if not caller_leads:
            continue
        if _user_belongs_to_group(db, group.id, data, target_id, target_auth):
            return True
    return False


def refresh_devotional_note_readers_impl(
    db: Any,
    req: https_fn.CallableRequest,
) -> dict[str, Any]:
    auth_uid = _require_auth(req)
    found = _user_for_auth(db, auth_uid)
    if found is None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message='A community profile is required',
        )
    caller_id, caller_data = found
    if not _profile_can_journal(caller_data):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='This profile cannot review journals',
        )
    data = req.data or {}
    user_id = _id_str(data.get('UserId'))
    group_id = _id_str(data.get('CellGroupId'))
    area_admin = _is_area_or_global_admin(_everyone_flags(db, auth_uid))
    if group_id:
        group_snap = db.collection('cell_groups').document(group_id).get()
        if not group_snap.exists:
            raise https_fn.HttpsError(
                code=https_fn.FunctionsErrorCode.NOT_FOUND,
                message='Cell group not found',
            )
        group_data = group_snap.to_dict() or {}
        leads = caller_id in _id_list(group_data.get('LeaderUserIds')) or (
            auth_uid in _id_list(group_data.get('LeaderAuthIds'))
        )
        leader_profile = _is_leader_profile(caller_data)
        if not (area_admin or leads or leader_profile):
            raise https_fn.HttpsError(
                code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
                message='Listed leaders and Leaders may refresh this group',
            )
        ids = user_ids_for_group_note_readers(db, group_id, group_data, group_data)
        written = sync_note_readers_for_users(db, ids) if (area_admin or leads) else 0
        return {'CellGroupId': group_id, 'written': written}
    if user_id:
        allowed = (
            area_admin
            or caller_id == user_id
            or _caller_is_listed_leader_of_user(db, caller_id, auth_uid, user_id)
        )
        if not allowed:
            raise https_fn.HttpsError(
                code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
                message='You cannot refresh note access for this person',
            )
        written = 1 if sync_note_readers_for_user(db, user_id) else 0
        return {'UserId': user_id, 'written': written}
    raise https_fn.HttpsError(
        code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
        message='UserId or CellGroupId is required',
    )


def opt_in_devotional_impl(
    db: Any,
    req: https_fn.CallableRequest,
) -> dict[str, Any]:
    auth_uid = _require_auth(req)
    found = _user_for_auth(db, auth_uid)
    if found is None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message='A community profile is required',
        )
    user_id, data = found
    if not _profile_can_journal(data):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='This profile cannot keep a journal',
        )
    member_ref = db.collection(MEMBERS_COLLECTION).document(user_id)
    existing = member_ref.get()
    if existing.exists:
        sync_note_readers_for_user(db, user_id)
        return {'optedIn': True, 'userId': user_id, 'already': True}
    listed, member = _listed_leader_or_member(db, user_id, auth_uid)
    if not (_is_leader_profile(data) or listed or member):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='Join a cell group before starting the journal',
        )
    member_ref.set({
        'UserId': user_id,
        'AuthID': auth_uid,
        'OptedInAt': firestore.SERVER_TIMESTAMP,
        'NoteReaderAuthIds': note_reader_auth_ids(db, user_id),
    })
    return {'optedIn': True, 'userId': user_id, 'already': False}


def set_devotional_plan_start_from_admin(req: https_fn.CallableRequest) -> dict:
    return set_devotional_plan_start_impl(firestore.client(), req)


def rebase_devotional_plan_from_admin(req: https_fn.CallableRequest) -> dict:
    return rebase_devotional_plan_impl(firestore.client(), req)


def advance_devotional_plan_now_from_admin(req: https_fn.CallableRequest) -> dict:
    return advance_devotional_plan_now_impl(firestore.client(), req)


def _normalize_reminder_time(raw: Any) -> str | None:
    text = str(raw or '').strip()
    parts = text.split(':')
    if len(parts) != 2:
        return None
    try:
        hour = int(parts[0])
        minute = int(parts[1])
    except ValueError:
        return None
    if hour < 0 or hour > 23 or minute < 0 or minute > 59:
        return None
    if not parts[0].isdigit() or not parts[1].isdigit():
        return None
    return f'{hour:02d}:{minute:02d}'


def set_devotional_reminder_impl(
    db: Any,
    req: https_fn.CallableRequest,
) -> dict[str, Any]:
    auth_uid = _require_auth(req)
    found = _user_for_auth(db, auth_uid)
    if found is None:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message='A community profile is required',
        )
    user_id, data = found
    if not _profile_can_journal(data):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='This profile cannot keep a journal',
        )
    member_ref = db.collection(MEMBERS_COLLECTION).document(user_id)
    existing = member_ref.get()
    if not existing.exists:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message='Start the journal before setting a reminder',
        )
    member = existing.to_dict() or {}
    if _id_str(member.get('AuthID')) != auth_uid:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='You can only set your own reminder',
        )
    payload = req.data or {}
    enabled = payload.get('ReminderEnabled') is True
    raw_time = payload.get('ReminderTime')
    if raw_time in (None, ''):
        clock = _normalize_reminder_time(member.get('ReminderTime')) or '07:00'
    else:
        clock = _normalize_reminder_time(raw_time)
        if clock is None:
            raise https_fn.HttpsError(
                code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
                message='Reminder time must be HH:mm',
            )
    member_ref.set({
        'ReminderEnabled': enabled,
        'ReminderTime': clock,
    }, merge=True)
    return {
        'userId': user_id,
        'ReminderEnabled': enabled,
        'ReminderTime': clock,
    }


def opt_in_devotional_from_request(req: https_fn.CallableRequest) -> dict:
    return opt_in_devotional_impl(firestore.client(), req)


def set_devotional_reminder_from_request(req: https_fn.CallableRequest) -> dict:
    return set_devotional_reminder_impl(firestore.client(), req)


def refresh_devotional_note_readers_from_request(
    req: https_fn.CallableRequest,
) -> dict:
    return refresh_devotional_note_readers_impl(firestore.client(), req)
