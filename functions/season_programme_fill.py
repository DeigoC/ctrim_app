"""Fill dated posts for seasons that have not ended.

The daily job and the area-admin callable share this writer.
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

from firebase_admin import firestore
from firebase_functions import https_fn

from season_fill import dates_for_line, london_today
from season_post_writer import allocate_event_id, create_dated_post


def _parse_iso(value: Any):
    text = str(value or '').strip()
    if len(text) != 10:
        return None
    try:
        return datetime.strptime(text, '%Y-%m-%d').date()
    except ValueError:
        return None


def _london_day(value: Any):
    from notification_schedule import as_utc, london_wall

    if isinstance(value, datetime):
        utc = as_utc(value)
    elif hasattr(value, 'timestamp'):
        utc = datetime.fromtimestamp(value.timestamp(), tz=timezone.utc)
    else:
        return None
    if utc is None:
        return None
    return london_wall(utc).date()


def _child_dates(db: Any, event_type_id: str) -> set:
    meta = (
        db.collection('events')
        .document(event_type_id)
        .collection('supplemental')
        .document('metadata')
        .get()
    )
    if not meta.exists:
        return set()
    children = (meta.to_dict() or {}).get('ChildrenIDs') or []
    found = set()
    for child_id in children:
        child_id = str(child_id).strip()
        if not child_id:
            continue
        head = db.collection('events').document(child_id).get()
        if not head.exists:
            continue
        day = _london_day((head.to_dict() or {}).get('EventDate'))
        if day is not None:
            found.add(day)
    return found


def _line_on_season(data: dict, post_tag_id: str | None) -> bool:
    wanted = (post_tag_id or '').strip()
    if not wanted:
        return True
    for line in data.get('Lines') or []:
        if not isinstance(line, dict):
            continue
        if str(line.get('PostTagId') or '').strip() == wanted:
            return True
    return False


def _empty_fill(*, line_found: bool) -> dict[str, Any]:
    return {
        'posts': 0,
        'filled': False,
        'lineFound': line_found,
        'lastError': None,
    }


def _fill_one_season(
    db: Any,
    doc_id: str,
    data: dict,
    *,
    today,
    now: datetime,
    allocate,
    post_tag_id: str | None = None,
) -> dict[str, Any]:
    """Create missing dated posts for one season. Optionally one line."""
    line_found = _line_on_season(data, post_tag_id)
    start = _parse_iso(data.get('StartDate'))
    end = _parse_iso(data.get('EndDate'))
    if start is None or end is None or end < today:
        # Empty window: zero posts is success. Do not pretend the line is missing.
        return _empty_fill(line_found=line_found)
    maintainer = str(data.get('MaintainerUserId') or '').strip()
    if not maintainer:
        return _empty_fill(line_found=line_found)

    wanted = (post_tag_id or '').strip()
    created = 0
    errors: list[str] = []
    for line in data.get('Lines') or []:
        if not isinstance(line, dict):
            continue
        if wanted and str(line.get('PostTagId') or '').strip() != wanted:
            continue
        event_type_id = str(line.get('EventTypePostId') or '').strip()
        template_id = str(line.get('DayTemplateId') or '').strip()
        existing = _child_dates(db, event_type_id) if event_type_id else set()
        pending = dates_for_line(
            line,
            season_start=start,
            season_end=end,
            today=today,
            existing_dates=existing,
        )
        if not pending:
            continue
        template_snap = db.collection('post_templates').document(template_id).get()
        if not template_snap.exists:
            errors.append(f'Missing template {template_id}')
            continue
        template = template_snap.to_dict() or {}
        for day in pending:
            try:
                create_dated_post(
                    db,
                    template=template,
                    post_tag_id=str(line.get('PostTagId') or '').strip(),
                    parent_id=event_type_id,
                    author_user_id=maintainer,
                    day=day,
                    now=now,
                    allocate_id=allocate,
                )
                created += 1
            except Exception as exc:  # noqa: BLE001 — one date must not stop the run
                errors.append(str(exc))
                break
    last_error = errors[0] if errors else None
    db.collection('season_programmes').document(doc_id).update({
        'LastFillAt': now,
        'LastError': last_error,
    })
    return {
        'posts': created,
        'filled': True,
        'lineFound': line_found,
        'lastError': last_error,
    }


def run_season_programme_fill(
    db: Any,
    *,
    now: datetime,
    allocate_id=None,
    season_id: str | None = None,
    post_tag_id: str | None = None,
) -> dict[str, Any]:
    """Create missing dated posts. Returns how many posts and seasons were touched.

    [season_id] limits the run to one season. [post_tag_id] limits it to one
    line of that season. The daily job leaves both unset.
    """
    today = london_today(now)
    iso = today.isoformat()
    created = 0
    seasons = 0
    missing = False
    line_found = True

    def _allocate():
        if allocate_id is not None:
            return allocate_id()
        return allocate_event_id(db)

    wanted_season = (season_id or '').strip()
    if wanted_season:
        snap = db.collection('season_programmes').document(wanted_season).get()
        if not snap.exists:
            return {
                'posts': 0,
                'seasons': 0,
                'missing': True,
                'lineFound': False,
                'lastError': None,
            }
        result = _fill_one_season(
            db,
            wanted_season,
            snap.to_dict() or {},
            today=today,
            now=now,
            allocate=_allocate,
            post_tag_id=post_tag_id,
        )
        return {
            'posts': result['posts'],
            'seasons': 1 if result['filled'] else 0,
            'missing': False,
            'lineFound': result['lineFound'],
            'lastError': result.get('lastError'),
        }

    query = db.collection('season_programmes').where('EndDate', '>=', iso)
    first_error = None
    for doc in query.stream():
        data = doc.to_dict() or {}
        result = _fill_one_season(
            db,
            doc.id,
            data,
            today=today,
            now=now,
            allocate=_allocate,
        )
        if not result['filled']:
            continue
        seasons += 1
        created += result['posts']
        if first_error is None and result.get('lastError'):
            first_error = result['lastError']
    return {
        'posts': created,
        'seasons': seasons,
        'missing': missing,
        'lineFound': line_found,
        'lastError': first_error,
    }


def _everyone_flags(db, auth_uid: str) -> dict:
    doc = db.collection('everyone').document(auth_uid).get()
    if not doc.exists:
        return {}
    return doc.to_dict() or {}


def _is_area_or_global_admin(flags: dict) -> bool:
    return flags.get('isAreaAdmin') is True or flags.get('isAdmin') is True


def fill_season_programme_now_impl(
    db,
    req: https_fn.CallableRequest,
    *,
    now: datetime | None = None,
) -> dict:
    """Area-admin on-demand fill. Same writer as the daily job. No push."""
    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            message='Authentication required',
        )
    flags = _everyone_flags(db, req.auth.uid)
    if not _is_area_or_global_admin(flags):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='Area admin required',
        )

    data = req.data or {}
    season_id = str(data.get('SeasonID', '')).strip()
    post_tag_id = str(data.get('PostTagId', '')).strip()
    if not season_id:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message='SeasonID is required',
        )

    result = run_season_programme_fill(
        db,
        now=now or datetime.now(timezone.utc),
        season_id=season_id,
        post_tag_id=post_tag_id or None,
    )
    if result.get('missing'):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.NOT_FOUND,
            message='That season was not found',
        )
    if post_tag_id and not result.get('lineFound'):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message='That service is not on this season',
        )
    last_error = result.get('lastError')
    if last_error:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.FAILED_PRECONDITION,
            message=str(last_error),
        )
    return {
        'posts': result.get('posts', 0),
        'seasons': result.get('seasons', 0),
    }


def fill_season_programme_now_from_admin(req: https_fn.CallableRequest) -> dict:
    return fill_season_programme_now_impl(firestore.client(), req)
