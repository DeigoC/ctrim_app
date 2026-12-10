"""Daily fill of dated posts for seasons that have not ended."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any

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


def run_season_programme_fill(db: Any, *, now: datetime, allocate_id=None) -> dict[str, int]:
    """Create missing dated posts. Returns how many posts and seasons were touched."""
    today = london_today(now)
    iso = today.isoformat()
    created = 0
    seasons = 0

    def _allocate():
        if allocate_id is not None:
            return allocate_id()
        return allocate_event_id(db)

    query = db.collection('season_programmes').where('EndDate', '>=', iso)
    for doc in query.stream():
        data = doc.to_dict() or {}
        end = _parse_iso(data.get('EndDate'))
        start = _parse_iso(data.get('StartDate'))
        if start is None or end is None or end < today:
            continue
        maintainer = str(data.get('MaintainerUserId') or '').strip()
        if not maintainer:
            continue
        seasons += 1
        errors: list[str] = []
        for line in data.get('Lines') or []:
            if not isinstance(line, dict):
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
                        allocate_id=_allocate,
                    )
                    created += 1
                except Exception as exc:  # noqa: BLE001 — one date must not stop the run
                    errors.append(str(exc))
                    break
        db.collection('season_programmes').document(doc.id).update({
            'LastFillAt': now,
            'LastError': errors[0] if errors else None,
        })
    return {'posts': created, 'seasons': seasons}
