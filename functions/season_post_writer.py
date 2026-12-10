"""Create one dated post from a day template. No push, no activity log.

The shape follows a leader's bulk create for the first schedule preset and
the first expected-people preset. The post tag is the season line's tag.
"""

from __future__ import annotations

from datetime import date, datetime, timezone
from typing import Any

from notification_schedule import as_utc, london_wall, london_wall_to_utc
from user_role_sync import sync_post_program_roles

_EMPTY_BODY = '[{"insert":"\\n"}]'


def _as_datetime(value: Any) -> datetime | None:
    if value is None:
        return None
    if isinstance(value, datetime):
        return as_utc(value)
    if hasattr(value, 'timestamp'):
        return datetime.fromtimestamp(value.timestamp(), tz=timezone.utc)
    return None


def _shift_clock(source: datetime | None, day: date) -> datetime | None:
    if source is None:
        hour, minute = 0, 0
    else:
        utc = as_utc(source)
        assert utc is not None
        wall = london_wall(utc)
        hour, minute = wall.hour, wall.minute
    shifted = london_wall_to_utc(day.year, day.month, day.day, hour, minute)
    if shifted is not None:
        return shifted
    return datetime(day.year, day.month, day.day, hour, minute, tzinfo=timezone.utc)


def allocate_event_id(db: Any) -> str:
    """Take the next `id_tracker/events` id inside a transaction."""
    from firebase_admin import firestore

    ref = db.collection('id_tracker').document('events')
    transaction = db.transaction()

    @firestore.transactional
    def _alloc(transaction):
        snap = ref.get(transaction=transaction)
        current = int((snap.to_dict() or {}).get('id'))
        transaction.update(ref, {'id': str(current + 1)})
        return str(current)

    return _alloc(transaction)


def _first_dict(raw: Any) -> dict[str, Any]:
    if isinstance(raw, list) and raw and isinstance(raw[0], dict):
        return raw[0]
    return {}


def _string_list(raw: Any) -> list[str]:
    if not isinstance(raw, list):
        return []
    return [str(item).strip() for item in raw if str(item).strip()]


def _cover(template: dict[str, Any]) -> dict[str, str] | None:
    for key in ('BodyMediaPool', 'HeadMediaPool', 'HeadMedia'):
        item = _first_dict(template.get(key))
        src = str(item.get('src') or '').strip()
        if not src:
            continue
        return {
            'src': src,
            'type': str(item.get('type') or 'img'),
            'title': str(item.get('title') or ''),
            'thumbnailSrc': str(item.get('thumbnailSrc') or ''),
        }
    return None


def _speakers(db: Any, template: dict[str, Any]) -> list[dict[str, str]]:
    uids = _string_list(template.get('LeadSpeakerUIDs'))
    legacy = str(template.get('LeadSpeakerUID') or '').strip()
    if not uids and legacy:
        uids = [legacy]
    speakers: list[dict[str, str]] = []
    for uid in uids[:3]:
        snap = db.collection('users').document(uid).get()
        data = snap.to_dict() if snap.exists else {}
        data = data or {}
        name = f"{data.get('Forename') or ''} {data.get('Surname') or ''}".strip()
        speakers.append({
            'UID': uid,
            'ImgSrc': str(data.get('ImgSrc') or ''),
            'Name': name,
        })
    return speakers


def _roles(
    raw_roles: Any,
    day: date,
    id_base: int,
) -> list[dict[str, Any]]:
    roles: list[dict[str, Any]] = []
    if not isinstance(raw_roles, list):
        return roles
    for index, role in enumerate(raw_roles):
        if not isinstance(role, dict):
            continue
        start = _as_datetime(role.get('start'))
        end = _as_datetime(role.get('end'))
        guests = role.get('for_guests')
        needs_people = role.get('requiresPeople')
        roles.append({
            'uids': _string_list(role.get('uids')),
            'detail': str(role.get('detail') or ''),
            'title': str(role.get('title') or ''),
            'start': None if start is None else _shift_clock(start, day),
            'end': None if end is None else _shift_clock(end, day),
            'for_guests': True if guests is None else bool(guests),
            'id': id_base + index,
            'tagIDs': _string_list(role.get('tagIDs')),
            'standing': bool(role.get('standing')),
            'requiresPeople': True if needs_people is None else bool(needs_people),
        })
    return roles


def build_dated_post(
    db: Any,
    *,
    template: dict[str, Any],
    post_id: str,
    post_tag_id: str,
    parent_id: str,
    author_user_id: str,
    day: date,
    now: datetime,
) -> dict[str, dict[str, Any]]:
    """Head plus supplemental docs for one dated instance."""
    preset = _first_dict(template.get('SchedulePresets'))
    expected = _first_dict(template.get('ExpectedAttendancePresets'))
    start_source = _as_datetime(preset.get('startTime') if preset else None)
    if start_source is None:
        start_source = _as_datetime(template.get('StartTime'))
    finish_source = _as_datetime(preset.get('finishTime') if preset else None)
    if finish_source is None:
        finish_source = _as_datetime(template.get('FinishTime'))
    raw_roles = preset.get('roles') if preset else None
    if not raw_roles:
        raw_roles = template.get('Roles') or []
    expected_ids = _string_list(expected.get('userIds') if expected else None)
    if not expected_ids:
        expected_ids = _string_list(template.get('ExpectedAttendeeUserIDs'))

    event_at = _shift_clock(start_source, day)
    finish_at = None if finish_source is None else _shift_clock(finish_source, day)
    cover = _cover(template)
    speakers = _speakers(db, template)
    first = speakers[0] if speakers else None
    subtitles = _string_list(template.get('Subtitles'))
    contributors = [
        uid for uid in _string_list(template.get('Contributors'))
        if uid != author_user_id
    ]
    body = str(template.get('Body') or '').strip() or _EMPTY_BODY
    gallery = template.get('Media') if isinstance(template.get('Media'), list) else []
    id_base = int(now.timestamp() * 1000)

    head = {
        'ID': post_id,
        'Title': str(template.get('Title') or '').strip() or 'Service',
        'Subtitle': subtitles[0] if subtitles else '',
        'Location': str(template.get('Location') or '').strip(),
        'TagIDs': [post_tag_id],
        'CellGroupIDs': [],
        'Media': [cover] if cover else [],
        'RecentDate': now,
        'EventDate': event_at,
        'InterestedCount': 0,
        'AttendeeCount': 0,
        'LeadSpeakerUID': None if first is None else first['UID'],
        'LeadSpeakerImgSrc': '' if first is None else first['ImgSrc'],
        'LeadSpeakerName': '' if first is None else first['Name'],
        'LeadSpeakers': speakers,
        'IsPeriodParent': False,
    }
    metadata = {
        'AuthorUID': author_user_id,
        'LastUID': author_user_id,
        'ContributorUIDs': contributors,
        'ParentID': parent_id,
        'ChildrenIDs': [],
        'Topics': _string_list(template.get('Topics')),
        'TagIDs': [post_tag_id],
        'CellGroupIDs': [],
        'LeadSpeakerUID': None if first is None else first['UID'],
        'LeadSpeakerUIDs': [speaker['UID'] for speaker in speakers],
        'IsPeriodParent': False,
    }
    program = {
        'AllDay': bool(template.get('AllDay')),
        'Online': bool(template.get('Online')),
        'Address': str(template.get('Address') or ''),
        'MapLink': str(template.get('MapLink') or ''),
        'FinishTime': finish_at,
        'Roles': _roles(raw_roles, day, id_base),
    }
    attendance = {
        'interested': {},
        'attendees': [],
        'expectedUserIds': expected_ids,
    }
    log = {
        'Logs': [{
            'uid': author_user_id,
            'log': 'Publication',
            'ts': now,
        }],
    }
    return {
        'head': head,
        'body': {'Body': body},
        'media': {'Media': gallery},
        'metadata': metadata,
        'program': program,
        'attendance': attendance,
        'log': log,
    }


def _link_parent(
    db: Any,
    *,
    parent_id: str,
    child_id: str,
    title: str,
    author_user_id: str,
    now: datetime,
) -> None:
    events = db.collection('events')
    meta_ref = events.document(parent_id).collection('supplemental').document('metadata')
    snap = meta_ref.get()
    data = dict(snap.to_dict() or {}) if snap.exists else {}
    children = list(data.get('ChildrenIDs') or [])
    if child_id not in children:
        children.append(child_id)
    data['ChildrenIDs'] = children
    meta_ref.set(data, merge=True)

    logs_ref = events.document(parent_id).collection('supplemental').document('logs')
    logs_snap = logs_ref.get()
    logs = []
    if logs_snap.exists:
        logs = list((logs_snap.to_dict() or {}).get('Logs') or [])
    logs.insert(0, {
        'uid': author_user_id,
        'log': f"Created related post: '{title}'",
        'ts': now,
    })
    logs_ref.set({'Logs': logs})
    events.document(parent_id).update({'RecentDate': now})


def create_dated_post(
    db: Any,
    *,
    template: dict[str, Any],
    post_tag_id: str,
    parent_id: str,
    author_user_id: str,
    day: date,
    now: datetime,
    allocate_id,
) -> str:
    post_id = str(allocate_id())
    docs = build_dated_post(
        db,
        template=template,
        post_id=post_id,
        post_tag_id=post_tag_id,
        parent_id=parent_id,
        author_user_id=author_user_id,
        day=day,
        now=now,
    )
    event_ref = db.collection('events').document(post_id)
    event_ref.set(docs['head'])
    supplemental = event_ref.collection('supplemental')
    supplemental.document('body').set(docs['body'])
    supplemental.document('media').set(docs['media'])
    supplemental.document('metadata').set(docs['metadata'])
    supplemental.document('program').set(docs['program'])
    supplemental.document('attendance').set(docs['attendance'])
    supplemental.document('logs').set(docs['log'])
    _link_parent(
        db,
        parent_id=parent_id,
        child_id=post_id,
        title=docs['head']['Title'],
        author_user_id=author_user_id,
        now=now,
    )
    db.collection('id_tracker').document('events').set(
        {'lastUpdate': int(now.timestamp() * 1000)},
        merge=True,
    )
    sync_post_program_roles(db, post_id)
    return post_id
