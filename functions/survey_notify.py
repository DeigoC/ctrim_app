"""Survey push: create/edit notifications and reminders for unsubmitted people.

Tokens stay on the server. Copy never includes answer text.
"""

from __future__ import annotations

from token_pruning import is_invalid_token_error, prune_invalid_tokens
from topic_message import build_multicast_message

_MULTICAST_BATCH_SIZE = 500

# Fields whose change is a manager save (create, questions, people, share).
# RecipientAuthIds alone is a later placeholder link — parked, no push.
_NOTIFY_FIELDS = (
    'Title',
    'Description',
    'Questions',
    'RecipientIds',
    'PostIds',
    'DueDate',
    'ShareReplies',
    'ShareWithMembers',
    'AllowResubmit',
)


def string_list(raw) -> list[str]:
    if not isinstance(raw, list):
        return []
    ids: list[str] = []
    seen: set[str] = set()
    for entry in raw:
        value = str(entry).strip()
        if not value or value in seen:
            continue
        seen.add(value)
        ids.append(value)
    return ids


def survey_unlocked(before: dict | None, after: dict | None) -> bool:
    """True when this write turns AllowResubmit on."""
    if after is None:
        return False
    after_open = after.get('AllowResubmit') is True
    before_open = (before or {}).get('AllowResubmit') is True
    return after_open and not before_open


def survey_change_kind(before: dict | None, after: dict | None) -> str | None:
    """`created`, `updated`, or None when this write should not notify."""
    if after is None:
        return None
    if before is None:
        return 'created'
    if survey_unlocked(before, after):
        return 'updated'
    for field in _NOTIFY_FIELDS:
        if field == 'AllowResubmit':
            continue
        if before.get(field) != after.get(field):
            return 'updated'
    return None


def survey_notification_copy(kind: str, survey_title: str) -> tuple[str, str]:
    title_text = str(survey_title or '').strip() or 'Survey'
    if kind == 'created':
        return 'New survey', title_text
    if kind == 'remind':
        return 'Survey reminder', title_text
    return 'Survey updated', title_text


def user_display_name(data: dict | None) -> str:
    forename = str((data or {}).get('Forename') or '').strip()
    surname = str((data or {}).get('Surname') or '').strip()
    full = f'{forename} {surname}'.strip()
    return full or 'Someone'


def survey_submit_copy(person_name: str, survey_title: str) -> tuple[str, str]:
    name = str(person_name or '').strip() or 'Someone'
    title_text = str(survey_title or '').strip() or 'Survey'
    return 'Survey submitted', f'{name} submitted {title_text}'


def progress_became_submitted(before: dict | None, after: dict | None) -> bool:
    """True when this progress write newly sets or changes SubmittedAt."""
    if after is None:
        return False
    after_stamp = after.get('SubmittedAt')
    if after_stamp is None:
        return False
    before_stamp = None if before is None else before.get('SubmittedAt')
    return before_stamp != after_stamp


def wants_survey_review(data: dict | None) -> bool:
    value = str((data or {}).get('SurveyReview') or '').strip().lower()
    return value in ('1', 'true')


def tokens_from_device_doc(data: dict | None) -> list[str]:
    raw = (data or {}).get('device_tokens')
    if not isinstance(raw, dict):
        return []
    return [str(token).strip() for token in raw.keys() if str(token).strip()]


def web_tokens_for_auth(web_doc: dict | None, auth_id: str) -> list[str]:
    if not auth_id:
        return []
    entries = (web_doc or {}).get('entries')
    if not isinstance(entries, dict):
        # Legacy flat map of token -> metadata.
        entries = web_doc or {}
    tokens: list[str] = []
    for token, meta in entries.items():
        token_text = str(token).strip()
        if not token_text or token_text in ('entries', 'lastUpdated'):
            continue
        if isinstance(meta, dict) and str(meta.get('authId') or '').strip() == auth_id:
            tokens.append(token_text)
    return tokens


def tokens_for_auth_ids(db, auth_ids: list[str]) -> dict[str, list[str]]:
    """Map each auth id to unique native + web tokens."""
    web_snap = db.collection('notification_tokens').document('web_tokens').get()
    web_doc = web_snap.to_dict() if getattr(web_snap, 'exists', False) else {}
    result: dict[str, list[str]] = {}
    for auth_id in auth_ids:
        if not auth_id:
            continue
        tokens: list[str] = []
        seen: set[str] = set()
        device_snap = (
            db.collection('everyone')
            .document(auth_id)
            .collection('supplemental')
            .document('device_tokens')
            .get()
        )
        device_data = device_snap.to_dict() if getattr(device_snap, 'exists', False) else {}
        for token in tokens_from_device_doc(device_data) + web_tokens_for_auth(
            web_doc, auth_id
        ):
            if token in seen:
                continue
            seen.add(token)
            tokens.append(token)
        result[auth_id] = tokens
    return result


def send_survey_multicast(
    *,
    tokens: list[str],
    title: str,
    body: str,
    survey_id: str,
    db=None,
    send_multicast=None,
    open_review: bool = False,
) -> dict:
    unique = [token for token in dict.fromkeys(tokens) if token]
    if not unique:
        return {
            'success_count': 0,
            'failure_count': 0,
            'invalid_token_count': 0,
            'successful_tokens': [],
        }

    if send_multicast is None:
        from firebase_admin import messaging
        send_multicast = messaging.send_each_for_multicast

    data = {'SurveyID': survey_id}
    if open_review:
        data['SurveyReview'] = '1'
    total_success = 0
    total_failure = 0
    invalid_tokens: list[str] = []
    successful_tokens: list[str] = []

    for start in range(0, len(unique), _MULTICAST_BATCH_SIZE):
        batch = unique[start:start + _MULTICAST_BATCH_SIZE]
        message = build_multicast_message(
            tokens=batch,
            title=title,
            body=body,
            data=data,
            ios_image='',
            android_image='',
        )
        response = send_multicast(message)
        batch_success = int(getattr(response, 'success_count', 0) or 0)
        total_success += batch_success
        total_failure += int(getattr(response, 'failure_count', 0) or 0)
        responses = getattr(response, 'responses', None) or []
        if responses:
            for idx, send_response in enumerate(responses):
                token = batch[idx] if idx < len(batch) else ''
                if getattr(send_response, 'success', False):
                    if token:
                        successful_tokens.append(token)
                    continue
                if token and is_invalid_token_error(
                    getattr(send_response, 'exception', None)
                ):
                    invalid_tokens.append(token)
        elif batch_success >= len(batch) and batch:
            # FCM omitted per-token rows; a full success still counts as delivered.
            successful_tokens.extend(batch)

    pruned = 0
    if invalid_tokens and db is not None:
        try:
            pruned = prune_invalid_tokens(db, invalid_tokens)
        except Exception as exc:  # noqa: BLE001 — best-effort cleanup
            print(f'Survey token prune failed: {exc}')

    return {
        'success_count': total_success,
        'failure_count': total_failure,
        'invalid_token_count': pruned,
        'successful_tokens': successful_tokens,
    }


def _client_send_result(send_result: dict) -> dict:
    return {
        'success_count': int(send_result.get('success_count') or 0),
        'failure_count': int(send_result.get('failure_count') or 0),
        'invalid_token_count': int(send_result.get('invalid_token_count') or 0),
    }


def notify_linked_recipients(
    db,
    survey_id: str,
    survey: dict,
    kind: str,
    *,
    send_multicast=None,
) -> dict:
    auth_ids = string_list(survey.get('RecipientAuthIds'))
    tokens_by_auth = tokens_for_auth_ids(db, auth_ids)
    tokens = [token for group in tokens_by_auth.values() for token in group]
    title, body = survey_notification_copy(kind, str(survey.get('Title') or ''))
    send_result = send_survey_multicast(
        tokens=tokens,
        title=title,
        body=body,
        survey_id=survey_id,
        db=db,
        send_multicast=send_multicast,
    )
    return {
        'kind': kind,
        'recipient_auth_count': len(auth_ids),
        'token_count': len(tokens),
        **_client_send_result(send_result),
    }


def notify_survey_on_write_impl(db, survey_id: str, before: dict | None, after: dict | None) -> dict:
    kind = survey_change_kind(before, after)
    if kind is None or after is None:
        return {'skipped': True, 'kind': kind}
    result = notify_linked_recipients(db, survey_id, after, kind)
    print(
        f'notify_survey_on_write survey={survey_id} kind={kind} '
        f"tokens={result.get('token_count')} success={result.get('success_count')}"
    )
    return result


def _user_is_placeholder(data: dict | None) -> bool:
    return (data or {}).get('IsPlaceholder') is True


def _as_datetime(value):
    if value is None:
        return None
    if hasattr(value, 'timestamp') or isinstance(value, (int, float)):
        return value
    return None


def _progress_submitted(data: dict | None, survey: dict | None = None) -> bool:
    stamp = (data or {}).get('SubmittedAt')
    if stamp is None:
        return False
    survey = survey or {}
    if survey.get('AllowResubmit') is not True:
        return True
    unlocked = _as_datetime(survey.get('UnlockedAt'))
    submitted = _as_datetime(stamp)
    if unlocked is None or submitted is None:
        return False
    return submitted >= unlocked


def remind_audience(db, survey_id: str, survey: dict) -> dict:
    """Linked unsubmitted recipients, plus how many unsubmitted people to skip."""
    recipient_ids = string_list(survey.get('RecipientIds'))
    reachable_auth: list[str] = []
    unreachable = 0
    submitted = 0
    seen_auth: set[str] = set()

    for user_id in recipient_ids:
        user_snap = db.collection('users').document(user_id).get()
        user = user_snap.to_dict() if getattr(user_snap, 'exists', False) else {}
        progress_snap = (
            db.collection('survey_requests')
            .document(survey_id)
            .collection('progress')
            .document(user_id)
            .get()
        )
        progress = (
            progress_snap.to_dict() if getattr(progress_snap, 'exists', False) else {}
        )
        if _progress_submitted(progress, survey):
            submitted += 1
            continue
        auth_id = str((user or {}).get('AuthID') or '').strip()
        if _user_is_placeholder(user) or not auth_id:
            unreachable += 1
            continue
        if auth_id in seen_auth:
            continue
        seen_auth.add(auth_id)
        reachable_auth.append(auth_id)

    tokens_by_auth = tokens_for_auth_ids(db, reachable_auth)
    tokens: list[str] = []
    reached = 0
    for auth_id in reachable_auth:
        person_tokens = tokens_by_auth.get(auth_id) or []
        if not person_tokens:
            unreachable += 1
            continue
        reached += 1
        tokens.extend(person_tokens)

    return {
        'auth_ids': reachable_auth,
        'tokens': tokens,
        'tokens_by_auth': tokens_by_auth,
        'reached': reached,
        'unreachable': unreachable,
        'submitted': submitted,
    }


def remind_reached_after_send(
    *,
    tokens_by_auth: dict[str, list[str]],
    successful_tokens: list[str] | set[str],
    unreachable: int,
) -> tuple[int, int]:
    """People with at least one successful FCM send, plus those who were not."""
    delivered = {str(token).strip() for token in successful_tokens if str(token).strip()}
    reached = 0
    missed = unreachable
    for tokens in tokens_by_auth.values():
        person_tokens = [token for token in tokens if token]
        if not person_tokens:
            continue
        if any(token in delivered for token in person_tokens):
            reached += 1
        else:
            missed += 1
    return reached, missed


def caller_can_manage_survey(db, uid: str, survey: dict) -> bool:
    if not uid:
        return False
    if uid in string_list(survey.get('ManagerAuthIds')):
        return True
    everyone = db.collection('everyone').document(uid).get()
    data = everyone.to_dict() if getattr(everyone, 'exists', False) else {}
    return (data or {}).get('isAreaAdmin') is True


def remind_survey_unsubmitted_impl(db, req, *, send_multicast=None) -> dict:
    from firebase_functions import https_fn

    if not req.auth or not req.auth.uid:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.UNAUTHENTICATED,
            message='Authentication required',
        )
    survey_id = str((req.data or {}).get('SurveyID', '')).strip()
    if not survey_id:
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.INVALID_ARGUMENT,
            message='SurveyID is required',
        )

    snap = db.collection('survey_requests').document(survey_id).get()
    if not getattr(snap, 'exists', False):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.NOT_FOUND,
            message='Survey not found',
        )
    survey = snap.to_dict() or {}
    if not caller_can_manage_survey(db, req.auth.uid, survey):
        raise https_fn.HttpsError(
            code=https_fn.FunctionsErrorCode.PERMISSION_DENIED,
            message='Not authorized to remind this survey',
        )

    audience = remind_audience(db, survey_id, survey)
    title, body = survey_notification_copy('remind', str(survey.get('Title') or ''))
    send_result = send_survey_multicast(
        tokens=audience['tokens'],
        title=title,
        body=body,
        survey_id=survey_id,
        db=db,
        send_multicast=send_multicast,
    )
    tokens_by_auth = {
        auth_id: list((audience.get('tokens_by_auth') or {}).get(auth_id) or [])
        for auth_id in audience.get('auth_ids') or []
    }
    reached, unreachable = remind_reached_after_send(
        tokens_by_auth=tokens_by_auth,
        successful_tokens=send_result.get('successful_tokens') or [],
        unreachable=int(audience.get('unreachable') or 0),
    )
    return {
        'reached': reached,
        'unreachable': unreachable,
        'submitted': audience['submitted'],
        **_client_send_result(send_result),
    }


def remind_survey_unsubmitted_from_request(req) -> dict:
    from firebase_admin import firestore
    return remind_survey_unsubmitted_impl(firestore.client(), req)


def manager_submit_audience(survey: dict, submitter_auth_id: str) -> list[str]:
    """Listed managers, minus the person who just submitted."""
    skip = str(submitter_auth_id or '').strip()
    return [
        auth_id
        for auth_id in string_list(survey.get('ManagerAuthIds'))
        if auth_id != skip
    ]


def notify_survey_on_submit_impl(
    db,
    survey_id: str,
    user_id: str,
    before: dict | None,
    after: dict | None,
    *,
    send_multicast=None,
) -> dict:
    if not progress_became_submitted(before, after):
        return {'skipped': True}

    survey_id = str(survey_id or '').strip()
    user_id = str(user_id or '').strip()
    if not survey_id or not user_id:
        return {'skipped': True}

    survey_snap = db.collection('survey_requests').document(survey_id).get()
    if not getattr(survey_snap, 'exists', False):
        return {'skipped': True, 'reason': 'missing-survey'}
    survey = survey_snap.to_dict() or {}

    user_snap = db.collection('users').document(user_id).get()
    user = user_snap.to_dict() if getattr(user_snap, 'exists', False) else {}
    submitter_auth = str((user or {}).get('AuthID') or '').strip()
    auth_ids = manager_submit_audience(survey, submitter_auth)
    tokens_by_auth = tokens_for_auth_ids(db, auth_ids)
    tokens = [token for group in tokens_by_auth.values() for token in group]
    title, body = survey_submit_copy(
        user_display_name(user),
        str(survey.get('Title') or ''),
    )
    send_result = send_survey_multicast(
        tokens=tokens,
        title=title,
        body=body,
        survey_id=survey_id,
        db=db,
        send_multicast=send_multicast,
        open_review=True,
    )
    result = {
        'kind': 'submitted',
        'manager_auth_count': len(auth_ids),
        'token_count': len(tokens),
        **_client_send_result(send_result),
    }
    print(
        f'notify_survey_on_submit survey={survey_id} user={user_id} '
        f"tokens={result.get('token_count')} success={result.get('success_count')}"
    )
    return result
