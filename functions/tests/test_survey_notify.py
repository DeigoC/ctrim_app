import unittest

from survey_notify import (
    caller_can_manage_survey,
    survey_change_kind,
    survey_notification_copy,
    tokens_from_device_doc,
    web_tokens_for_auth,
)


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
        class _Doc:
            def __init__(self, data, exists=True):
                self._data = data
                self.exists = exists

            def to_dict(self):
                return self._data

        class _Everyone:
            def document(self, uid):
                return self

            def get(self):
                return _Doc({'isAreaAdmin': True})

        class _Db:
            def collection(self, name):
                return _Everyone()

        survey = {'ManagerAuthIds': ['lead-1']}
        self.assertTrue(caller_can_manage_survey(_Db(), 'lead-1', survey))
        self.assertTrue(caller_can_manage_survey(_Db(), 'admin-1', survey))
        self.assertFalse(caller_can_manage_survey(_Db(), '', survey))


if __name__ == '__main__':
    unittest.main()
