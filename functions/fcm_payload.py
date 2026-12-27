"""Sanitize FCM topic names and notification image URLs; web click deep links."""

from __future__ import annotations

import re

from urllib.parse import quote

# FCM topic names: [a-zA-Z0-9-_.~%]+
_FCM_TOPIC_PATTERN = re.compile(r'^[a-zA-Z0-9\-_.~%]+$')
_DRIVE_HOST_HINTS = (
    'drive.google.com',
    'drive.usercontent.google.com',
)
# Same origin as ShareWebAppPage.webAppLink — FCM web click fallback.
_WEB_APP_ORIGIN = 'https://ctrim.org'


def is_valid_fcm_topic(topic: str) -> bool:
    return bool(topic) and _FCM_TOPIC_PATTERN.fullmatch(topic) is not None


_ONLINE_SUFFIX = re.compile(r'\s*\(Online\)\s*$', re.IGNORECASE)


def location_name_for_streams(location_name: str | None) -> str:
    """Strip a trailing `(Online)` the same way `NotificationTopics` does."""
    return _ONLINE_SUFFIX.sub('', str(location_name or '')).strip()


def location_slug(location_name: str | None) -> str:
    cleaned = location_name_for_streams(location_name).lower()
    cleaned = re.sub(r'[^a-z0-9]+', '-', cleaned)
    return cleaned.strip('-')


def location_umbrella(location_name: str | None) -> str:
    """FCM topic for a location audience.

    Belfast stays the literal `Belfast`. Other names that are already valid
    topic ids (`Portadown`) are used as-is. Spaces (`North Coast`) become a slug.
    """
    name = location_name_for_streams(location_name)
    if location_slug(name) == 'belfast' or not name:
        return 'Belfast'
    if is_valid_fcm_topic(name):
        return name
    return location_slug(name)


def fcm_image_url(url: str | None) -> str:
    """Return an HTTPS image URL FCM can fetch, or empty to omit the image.

    Google Drive share/uc links usually 403 or return HTML to FCM's crawler,
    which makes messaging.send fail for the whole notification.
    """
    if not url:
        return ''
    trimmed = str(url).strip()
    if not trimmed.lower().startswith('https://'):
        return ''
    lowered = trimmed.lower()
    if any(hint in lowered for hint in _DRIVE_HOST_HINTS):
        return ''
    return trimmed


def looks_like_image_error(exc: BaseException) -> bool:
    text = str(exc).lower()
    return 'image' in text or 'icon' in text


_INFO_PAGE_ALIASES = {
    'assets/info/ctrim_info/core_values.json': 'core_values',
    'assets/info/ctrim_info/4xd.json': '4xd',
    'assets/info/ctrim_info/cell_group.json': 'cell_group',
    'assets/info/ctrim_info/devotionals.json': 'devotionals',
}


def _info_document_id(raw: str) -> str:
    return _INFO_PAGE_ALIASES.get(raw, raw)


def web_click_link(data_dict: dict | None) -> str:
    """Absolute web URL FCM should open when the notification is tapped."""
    data = data_dict or {}
    post_id = str(data.get('PostID', '')).strip()
    if post_id:
        return f'{_WEB_APP_ORIGIN}/post/{quote(post_id, safe="")}'
    info_page = str(data.get('InfoPage', '')).strip()
    if info_page:
        info_id = _info_document_id(info_page)
        return f'{_WEB_APP_ORIGIN}/info/{quote(info_id, safe="")}'
    survey_id = str(data.get('SurveyID', '')).strip()
    if survey_id:
        path = f'{_WEB_APP_ORIGIN}/personal/surveys/{quote(survey_id, safe="")}'
        review = str(data.get('SurveyReview', '')).strip().lower()
        if review in ('1', 'true'):
            return f'{path}?review=1'
        return path
    devotionals = str(data.get('Devotional', '')).strip().lower()
    if devotionals in ('1', 'true'):
        return f'{_WEB_APP_ORIGIN}/personal/devotionals'
    return f'{_WEB_APP_ORIGIN}/'
