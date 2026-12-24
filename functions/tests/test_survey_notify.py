import sys
import types
import unittest

if 'firebase_functions' not in sys.modules:
    firebase_functions = types.ModuleType('firebase_functions')
    https_fn = types.ModuleType('firebase_functions.https_fn')

    class _HttpsError(Exception):
        def __init__(self, code=None, message=''):
            super().__init__(message)
            self.code = code
            self.message = message

    class _FunctionsErrorCode:
        UNAUTHENTICATED = 'UNAUTHENTICATED'
        PERMISSION_DENIED = 'PERMISSION_DENIED'
        INVALID_ARGUMENT = 'INVALID_ARGUMENT'
        NOT_FOUND = 'NOT_FOUND'

    https_fn.HttpsError = _HttpsError
    https_fn.FunctionsErrorCode = _FunctionsErrorCode
    https_fn.CallableRequest = object
    firebase_functions.https_fn = https_fn
    sys.modules['firebase_functions'] = firebase_functions
    sys.modules['firebase_functions.https_fn'] = https_fn

from survey_notify import (  # noqa: E402
    caller_can_manage_survey,
    manager_submit_audience,
    notify_survey_on_submit_impl,
    progress_became_submitted,
    remind_audience,
    remind_reached_after_send,
    remind_survey_unsubmitted_impl,
    survey_change_kind,
    survey_notification_copy,
    survey_submit_copy,
    tokens_from_device_doc,
    user_display_name,
    web_tokens_for_auth,
)


class _Snap:
    def __init__(self, data=None, exists=True):
        self._data = data or {}
        self.exists = exists

    def to_dict(self):
        return self._data


class _Doc:
    def __init__(self, db, path):
        self._db = db
        self._path = path

    def get(self):
        if self._path not in self._db.docs:
            return _Snap({}, exists=False)
        return _Snap(self._db.docs[self._path], exists=True)

    def collection(self, name):
        return _Collection(self._db, f'{self._path}/{name}')


class _Collection:
    def __init__(self, db, path):
        self._db = db
        self._path = path

    def document(self, doc_id):
        return _Doc(self._db, f'{self._path}/{doc_id}')


class _Db:
    def __init__(self, docs):
        self.docs = docs

    def collection(self, name):
        return _Collection(self, name)


class _SendResponse:
    def __init__(self, success, exception=None):
        self.success = success
        self.exception = exception


class _MulticastResponse:
    def __init__(self, successes):
        self.responses = [_SendResponse(ok) for ok in successes]
        self.success_count = sum(1 for ok in successes if ok)
        self.failure_count = sum(1 for ok in successes if not ok)


class _Auth:
    def __init__(self, uid):
        self.uid = uid


class _Req:
    def __init__(self, uid, data):
        self.auth = _Auth(uid) if uid else None
        self.data = data


def _survey_docs():
    return {
        'survey_requests/s1': {
            'Title': 'Cell night',
            'RecipientIds': [
                'draft',
                'done',
                'placeholder',
                'no-token',
                'reachable',
            ],
            'ManagerAuthIds': ['lead-1'],
        },
        'users/draft': {'AuthID': 'auth-draft', 'IsPlaceholder': False},
        'users/done': {'AuthID': 'auth-done', 'IsPlaceholder': False},
        'users/placeholder': {'AuthID': '', 'IsPlaceholder': True},
        'users/no-token': {'AuthID': 'auth-none', 'IsPlaceholder': False},
        'users/reachable': {'AuthID': 'auth-ok', 'IsPlaceholder': False},
        'survey_requests/s1/progress/draft': {'StartedAt': 'now'},
        'survey_requests/s1/progress/done': {'SubmittedAt': 'now'},
        'everyone/auth-draft/supplemental/device_tokens': {
            'device_tokens': {'tok-draft': 'ios'},
        },
        'everyone/auth-ok/supplemental/device_tokens': {
            'device_tokens': {'tok-ok': 'ios'},
        },
        'notification_tokens/web_tokens': {'entries': {}},
        'everyone/lead-1': {'isAreaAdmin': False},
        'everyone/admin-1': {'isAreaAdmin': True},
        'everyone/member-1': {'isAreaAdmin': False},
    }


class SurveyNotifyTests(unittest.TestCase):
    def test_create_notifies(self):
        self.assertEqual(
            survey_change_kind(None, {'Title': 'Ask', 'ShareReplies': False}),
            'created',
        )

    def test_manager_save_notifies(self):
        before = {
            'Title': 'Ask',
            'Questions': [{'Id': 'q1'}],
            'RecipientIds': ['u1'],
            'ShareReplies': False,
            'ManagerAuthIds': ['lead'],
            'RecipientAuthIds': ['a1'],
        }
        after_question = dict(before)
        after_question['Questions'] = [{'Id': 'q1'}, {'Id': 'q2'}]
        self.assertEqual(survey_change_kind(before, after_question), 'updated')

        after_share = dict(before)
        after_share['ShareReplies'] = True
        self.assertEqual(survey_change_kind(before, after_share), 'updated')

        after_members = dict(before)
        after_members['ShareWithMembers'] = True
        self.assertEqual(survey_change_kind(before, after_members), 'updated')

        after_unlock = dict(before)
        after_unlock['AllowResubmit'] = True
        self.assertEqual(survey_change_kind(before, after_unlock), 'updated')

        locked_again = dict(after_unlock)
        locked_again['AllowResubmit'] = False
        self.assertIsNone(survey_change_kind(after_unlock, locked_again))

        after_people = dict(before)
        after_people['RecipientIds'] = ['u1', 'u2']
        self.assertEqual(survey_change_kind(before, after_people), 'updated')

    def test_manager_or_auth_refresh_does_not_notify(self):
        before = {
            'Title': 'Ask',
            'ShareReplies': False,
            'ManagerAuthIds': ['lead'],
            'RecipientAuthIds': ['a1'],
        }
        after_managers = dict(before)
        after_managers['ManagerAuthIds'] = ['lead', 'co']
        self.assertIsNone(survey_change_kind(before, after_managers))

        after_link = dict(before)
        after_link['RecipientAuthIds'] = ['a1', 'a2']
        self.assertIsNone(survey_change_kind(before, after_link))

    def test_delete_does_not_notify(self):
        self.assertIsNone(survey_change_kind({'Title': 'Ask'}, None))

    def test_copy_never_needs_answer_text(self):
        self.assertEqual(
            survey_notification_copy('created', 'Cell night'),
            ('New survey', 'Cell night'),
        )
        self.assertEqual(
            survey_notification_copy('updated', 'Cell night'),
            ('Survey updated', 'Cell night'),
        )
        self.assertEqual(
            survey_notification_copy('remind', ''),
            ('Survey reminder', 'Survey'),
        )
        self.assertEqual(
            survey_submit_copy('Mel Member', 'Cell night'),
            ('Survey submitted', 'Mel Member submitted Cell night'),
        )
        self.assertEqual(
            survey_submit_copy('', ''),
            ('Survey submitted', 'Someone submitted Survey'),
        )
        self.assertNotIn('answer', survey_submit_copy('Mel', 'Ask')[1].lower())

    def test_token_helpers(self):
        self.assertEqual(
            tokens_from_device_doc({'device_tokens': {'tok-a': 'ios', '': 'web'}}),
            ['tok-a'],
        )
        self.assertEqual(
            web_tokens_for_auth(
                {
                    'entries': {
                        'web-1': {'authId': 'auth-1'},
                        'web-2': {'authId': 'auth-2'},
                    }
                },
                'auth-1',
            ),
            ['web-1'],
        )

    def test_manager_or_area_admin_may_remind(self):
        db = _Db(_survey_docs())
        survey = {'ManagerAuthIds': ['lead-1']}
        self.assertTrue(caller_can_manage_survey(db, 'lead-1', survey))
        self.assertTrue(caller_can_manage_survey(db, 'admin-1', survey))
        self.assertFalse(caller_can_manage_survey(db, 'member-1', survey))
        self.assertFalse(caller_can_manage_survey(db, '', survey))

    def test_remind_audience_skips_submitted_placeholder_and_missing_token(self):
        db = _Db(_survey_docs())
        survey = db.docs['survey_requests/s1']
        audience = remind_audience(db, 's1', survey)

        self.assertEqual(audience['submitted'], 1)
        self.assertEqual(audience['reached'], 2)
        self.assertEqual(audience['unreachable'], 2)
        self.assertEqual(sorted(audience['auth_ids']), ['auth-draft', 'auth-none', 'auth-ok'])
        self.assertEqual(sorted(audience['tokens']), ['tok-draft', 'tok-ok'])

    def test_remind_audience_includes_people_who_must_submit_again(self):
        docs = _survey_docs()
        docs['survey_requests/s1']['AllowResubmit'] = True
        docs['survey_requests/s1']['UnlockedAt'] = 20
        docs['survey_requests/s1/progress/done']['SubmittedAt'] = 10
        docs['everyone/auth-done/supplemental/device_tokens'] = {
            'device_tokens': {'tok-done': 'ios'},
        }
        db = _Db(docs)
        audience = remind_audience(db, 's1', db.docs['survey_requests/s1'])
        self.assertEqual(audience['submitted'], 0)
        self.assertIn('auth-done', audience['auth_ids'])

    def test_remind_audience_skips_people_who_submitted_after_unlock(self):
        docs = _survey_docs()
        docs['survey_requests/s1']['AllowResubmit'] = True
        docs['survey_requests/s1']['UnlockedAt'] = 20
        docs['survey_requests/s1/progress/done']['SubmittedAt'] = 30
        docs['everyone/auth-done/supplemental/device_tokens'] = {
            'device_tokens': {'tok-done': 'ios'},
        }
        db = _Db(docs)
        audience = remind_audience(db, 's1', db.docs['survey_requests/s1'])
        self.assertEqual(audience['submitted'], 1)
        self.assertNotIn('auth-done', audience['auth_ids'])
        self.assertNotIn('tok-done', audience['tokens'])

    def test_remind_reached_after_send_counts_delivery_not_token_presence(self):
        reached, unreachable = remind_reached_after_send(
            tokens_by_auth={
                'auth-draft': ['tok-draft'],
                'auth-ok': ['tok-ok', 'tok-ok-web'],
                'auth-none': [],
            },
            successful_tokens=['tok-ok-web'],
            unreachable=2,
        )
        self.assertEqual(reached, 1)
        self.assertEqual(unreachable, 3)

    def test_non_manager_cannot_remind(self):
        db = _Db(_survey_docs())
        with self.assertRaises(Exception) as raised:
            remind_survey_unsubmitted_impl(
                db,
                _Req('member-1', {'SurveyID': 's1'}),
                send_multicast=lambda _message: _MulticastResponse([True]),
            )
        error = raised.exception
        self.assertEqual(getattr(error, 'code', None), 'PERMISSION_DENIED')

    def test_remind_result_uses_fcm_success(self):
        db = _Db(_survey_docs())

        def send_multicast(message):
            tokens = list(getattr(message, 'tokens', []) or [])
            # Draft token fails; the other reachable person succeeds.
            return _MulticastResponse([token != 'tok-draft' for token in tokens])

        result = remind_survey_unsubmitted_impl(
            db,
            _Req('lead-1', {'SurveyID': 's1'}),
            send_multicast=send_multicast,
        )
        self.assertEqual(result['reached'], 1)
        self.assertEqual(result['unreachable'], 3)
        self.assertEqual(result['submitted'], 1)
        self.assertEqual(result['success_count'], 1)
        self.assertNotIn('successful_tokens', result)
        self.assertNotIn('tokens', result)

    def test_draft_progress_does_not_count_as_submit(self):
        self.assertFalse(progress_became_submitted(None, {'UpdatedAt': 'now'}))
        self.assertFalse(
            progress_became_submitted(
                {'SubmittedAt': 'then'},
                {'SubmittedAt': 'then', 'UpdatedAt': 'now'},
            )
        )
        self.assertTrue(progress_became_submitted(None, {'SubmittedAt': 'now'}))
        self.assertTrue(
            progress_became_submitted(
                {'StartedAt': 'then'},
                {'SubmittedAt': 'now'},
            )
        )
        self.assertTrue(
            progress_became_submitted(
                {'SubmittedAt': 'then'},
                {'SubmittedAt': 'again'},
            )
        )

    def test_submit_audience_skips_the_submitter_and_unlisted_admins(self):
        survey = {'ManagerAuthIds': ['lead-1', 'co-1']}
        self.assertEqual(
            manager_submit_audience(survey, 'lead-1'),
            ['co-1'],
        )
        self.assertEqual(
            manager_submit_audience(survey, 'member-1'),
            ['lead-1', 'co-1'],
        )
        self.assertEqual(manager_submit_audience(survey, ''), ['lead-1', 'co-1'])
        self.assertNotIn('admin-1', manager_submit_audience(survey, 'member-1'))

    def test_submit_notifies_listed_managers_and_opens_review(self):
        docs = _survey_docs()
        docs['users/reachable'] = {
            'AuthID': 'auth-ok',
            'IsPlaceholder': False,
            'Forename': 'Mel',
            'Surname': 'Member',
        }
        docs['everyone/lead-1/supplemental/device_tokens'] = {
            'device_tokens': {'tok-lead': 'ios'},
        }
        docs['everyone/co-1/supplemental/device_tokens'] = {
            'device_tokens': {'tok-co': 'ios'},
        }
        docs['survey_requests/s1']['ManagerAuthIds'] = ['lead-1', 'co-1']
        db = _Db(docs)
        sent = {}

        def send_multicast(message):
            sent['data'] = dict(getattr(message, 'data', {}) or {})
            sent['title'] = message.notification.title
            sent['body'] = message.notification.body
            tokens = list(getattr(message, 'tokens', []) or [])
            return _MulticastResponse([True] * len(tokens))

        skipped = notify_survey_on_submit_impl(
            db,
            's1',
            'reachable',
            None,
            {'UpdatedAt': 'now'},
            send_multicast=send_multicast,
        )
        self.assertTrue(skipped.get('skipped'))
        self.assertEqual(sent, {})

        result = notify_survey_on_submit_impl(
            db,
            's1',
            'reachable',
            {'StartedAt': 'then'},
            {'SubmittedAt': 'now'},
            send_multicast=send_multicast,
        )
        self.assertEqual(result['kind'], 'submitted')
        self.assertEqual(result['manager_auth_count'], 2)
        self.assertEqual(sorted(sent['data'].keys()), ['SurveyID', 'SurveyReview'])
        self.assertEqual(sent['data']['SurveyID'], 's1')
        self.assertEqual(sent['data']['SurveyReview'], '1')
        self.assertEqual(sent['title'], 'Survey submitted')
        self.assertEqual(sent['body'], 'Mel Member submitted Cell night')
        self.assertNotIn('Answers', sent['body'])

    def test_submitter_who_is_a_manager_is_not_notified(self):
        docs = _survey_docs()
        docs['users/reachable'] = {
            'AuthID': 'lead-1',
            'Forename': 'Lee',
            'Surname': 'Leader',
        }
        docs['everyone/lead-1/supplemental/device_tokens'] = {
            'device_tokens': {'tok-lead': 'ios'},
        }
        db = _Db(docs)
        sent_tokens = []

        def send_multicast(message):
            sent_tokens.extend(list(getattr(message, 'tokens', []) or []))
            return _MulticastResponse([True] * len(sent_tokens))

        result = notify_survey_on_submit_impl(
            db,
            's1',
            'reachable',
            None,
            {'SubmittedAt': 'now'},
            send_multicast=send_multicast,
        )
        self.assertEqual(result['manager_auth_count'], 0)
        self.assertEqual(result['token_count'], 0)
        self.assertEqual(sent_tokens, [])

    def test_user_display_name(self):
        self.assertEqual(
            user_display_name({'Forename': 'Mel', 'Surname': 'Member'}),
            'Mel Member',
        )
        self.assertEqual(user_display_name({}), 'Someone')


if __name__ == '__main__':
    unittest.main()
