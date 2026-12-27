"""Personal devotionals reminder on the 15-minute London tick.

Sends only to that member's device and web tokens. Payload has no note text.
Skip when today's progress is already submitted.
"""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Any, Callable

from firebase_admin import messaging

from devotional_plan import (
    DAYS_COLLECTION,
    MEMBERS_COLLECTION,
    book_name,
    iso,
    london_today,
    parse_chapter,
)
from notification_schedule import (
    LOOKBACK,
    as_utc,
    london_wall_to_utc,
    parse_clock,
)
from survey_notify import tokens_for_auth_ids
from token_pruning import is_invalid_token_error, prune_invalid_tokens
from topic_message import build_multicast_message

DEFAULT_TIME = '07:00'
_MULTICAST_BATCH_SIZE = 500


def normalize_clock(raw: Any) -> str | None:
    parsed = parse_clock(str(raw or '').strip())
    if parsed is None:
        return None
    hour, minute = parsed
    return f'{hour:02d}:{minute:02d}'


def reminder_copy(chapter_ref: str) -> tuple[str, str]:
    title = 'Devotionals'
    reference = str(chapter_ref or '').strip()
    if reference:
        return title, f"Today's chapter is {reference}."
    return title, "Time for today's journal."


def reminder_payload() -> dict[str, str]:
    """Tap target only. Never journal words."""
    return {'Devotional': '1'}


def _chapter_ref(db: Any, today: str) -> str:
    snap = db.collection(DAYS_COLLECTION).document(today).get()
    if not getattr(snap, 'exists', False):
        return ''
    data = snap.to_dict() or {}
    parsed = parse_chapter(data.get('BookIndex'), data.get('Chapter'))
    if parsed is None:
        return ''
    name = str(data.get('BookName') or '').strip() or book_name(parsed[0])
    if not name:
        return ''
    return f'{name} {parsed[1]}'


def _profile_can_journal(data: dict | None) -> bool:
    row = data or {}
    auth_id = str(row.get('AuthID') or '').strip()
    if not auth_id:
        return False
    if row.get('IsPlaceholder') is True:
        return False
    status = str(row.get('Status') or 'active').strip() or 'active'
    return status == 'active'


def _submitted_today(db: Any, user_id: str, today: str) -> bool:
    snap = (
        db.collection(MEMBERS_COLLECTION)
        .document(user_id)
        .collection('progress')
        .document(today)
        .get()
    )
    if not getattr(snap, 'exists', False):
        return False
    data = snap.to_dict() or {}
    return data.get('SubmittedAt') is not None


def reminder_due(
    member: dict,
    *,
    today: str,
    now_utc: datetime,
) -> bool:
    if member.get('ReminderEnabled') is not True:
        return False
    if str(member.get('LastReminderDate') or '').strip() == today:
        return False
    clock = normalize_clock(member.get('ReminderTime') or DEFAULT_TIME)
    if clock is None:
        return False
    hour, minute = parse_clock(clock) or (7, 0)
    year, month, day = (int(part) for part in today.split('-'))
    trigger = london_wall_to_utc(year, month, day, hour, minute)
    if trigger is None:
        return False
    if now_utc < trigger:
        return False
    return now_utc < trigger + LOOKBACK


def send_devotional_reminder(
    *,
    db: Any,
    auth_id: str,
    title: str,
    body: str,
    send_multicast: Callable[[messaging.MulticastMessage], Any] | None = None,
) -> dict[str, Any]:
    if send_multicast is None:
        send_multicast = messaging.send_each_for_multicast
    tokens = tokens_for_auth_ids(db, [auth_id]).get(auth_id) or []
    unique = [token for token in dict.fromkeys(tokens) if token]
    if not unique:
        raise RuntimeError('No device tokens for this account')

    data = reminder_payload()
    success = 0
    failure = 0
    invalid_tokens: list[str] = []

    for start in range(0, len(unique), _MULTICAST_BATCH_SIZE):
        batch = unique[start:start + _MULTICAST_BATCH_SIZE]
        response = send_multicast(
            build_multicast_message(
                tokens=batch,
                title=title,
                body=body,
                data=data,
                ios_image='',
                android_image='',
            )
        )
        batch_success = int(getattr(response, 'success_count', 0) or 0)
        success += batch_success
        failure += int(getattr(response, 'failure_count', 0) or 0)
        responses = getattr(response, 'responses', None) or []
        if responses:
            for idx, send_response in enumerate(responses):
                token = batch[idx] if idx < len(batch) else ''
                if getattr(send_response, 'success', False):
                    continue
                if token and is_invalid_token_error(
                    getattr(send_response, 'exception', None)
                ):
                    invalid_tokens.append(token)

    if invalid_tokens:
        try:
            prune_invalid_tokens(db, invalid_tokens)
        except Exception as exc:  # noqa: BLE001 — best-effort cleanup
            print(f'Devotional reminder token prune failed: {exc}')

    if success <= 0:
        raise RuntimeError('Devotional reminder send failed')
    return {'success_count': success, 'failure_count': failure}


def _stamp(ref: Any, fields: dict[str, Any]) -> None:
    ref.set(fields, merge=True)


def run_devotional_reminders(
    db: Any,
    now: datetime | None = None,
    send_multicast: Callable[[messaging.MulticastMessage], Any] | None = None,
) -> dict[str, int]:
    """Send due personal reminders. One extra progress read per due member."""
    now_utc = as_utc(now) or datetime.now(timezone.utc)
    assert now_utc is not None
    today = iso(london_today(now_utc))
    chapter_ref = _chapter_ref(db, today)
    title, body = reminder_copy(chapter_ref)
    members = 0
    due = 0
    sent = 0
    skipped = 0

    for snap in (
        db.collection(MEMBERS_COLLECTION)
        .where('ReminderEnabled', '==', True)
        .stream()
    ):
        members += 1
        data = snap.to_dict() or {}
        user_id = str(getattr(snap, 'id', '') or data.get('UserId') or '').strip()
        if not user_id or not reminder_due(data, today=today, now_utc=now_utc):
            continue
        due += 1
        ref = db.collection(MEMBERS_COLLECTION).document(user_id)
        auth_id = str(data.get('AuthID') or '').strip()
        user_snap = db.collection('users').document(user_id).get()
        user_data = user_snap.to_dict() if getattr(user_snap, 'exists', False) else {}
        if not auth_id or not _profile_can_journal(user_data):
            skipped += 1
            continue
        if _submitted_today(db, user_id, today):
            _stamp(ref, {
                'LastReminderDate': today,
                'LastReminderStatus': 'skipped',
                'LastReminderError': '',
                'LastReminderAt': now_utc,
            })
            skipped += 1
            continue
        try:
            send_devotional_reminder(
                db=db,
                auth_id=auth_id,
                title=title,
                body=body,
                send_multicast=send_multicast,
            )
        except Exception as exc:  # noqa: BLE001 — retry within the lookback
            print(f'devotional reminder failed user={user_id}: {exc}')
            _stamp(ref, {'LastReminderError': str(exc)[:500]})
            continue
        _stamp(ref, {
            'LastReminderDate': today,
            'LastReminderStatus': 'sent',
            'LastReminderError': '',
            'LastReminderAt': now_utc,
        })
        sent += 1

    print(
        'devotional_reminders '
        f'members={members} due={due} sent={sent} skipped={skipped}'
    )
    return {
        'members': members,
        'due': due,
        'sent': sent,
        'skipped': skipped,
    }
