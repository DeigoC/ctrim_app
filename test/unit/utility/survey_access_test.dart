import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/utility/survey_access.dart';
import 'package:ctrim_app/utility/survey_recipients.dart';

User _user({
  required String id,
  bool isLeader = false,
  bool isAreaAdmin = false,
  bool isPlaceholder = false,
  String status = UserStatus.active,
  String authID = 'auth',
}) {
  return User(
    id: id,
    forname: 'Ada',
    surname: 'Lovelace',
    isLeader: isLeader,
    isAreaAdmin: isAreaAdmin,
    isPlaceholder: isPlaceholder,
    status: status,
    authID: authID,
  );
}

CellGroup _group({
  List<String> leaderUserIds = const [],
  List<String> leaderAuthIds = const [],
}) {
  return CellGroup(
    id: 'cg',
    name: 'Tuesday',
    leaderUserIds: leaderUserIds,
    leaderAuthIds: leaderAuthIds,
  );
}

void main() {
  group('SurveyAccess', () {
    test('guests cannot create, review, or answer', () {
      final guest = _user(id: 'g', authID: '');
      final group = _group(leaderUserIds: ['g']);

      expect(
        SurveyAccess.managesCellGroupSurvey(
          actor: guest,
          group: group,
          isGuest: true,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canReadReplies(
          actor: guest,
          group: group,
          shareReplies: true,
          isGuest: true,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canAnswer(
          actor: guest,
          isGuest: true,
          recipientIds: ['g'],
        ),
        isFalse,
      );
    });

    test('a listed leader reviews while sharing is off', () {
      final leader = _user(id: 'lead', isLeader: false, authID: 'auth-lead');
      final group = _group(
        leaderUserIds: ['lead'],
        leaderAuthIds: ['auth-lead'],
      );

      expect(
        SurveyAccess.managesCellGroupSurvey(
          actor: leader,
          group: group,
          isGuest: false,
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canReadReplies(
          actor: leader,
          group: group,
          shareReplies: false,
          isGuest: false,
        ),
        isTrue,
      );
    });

    test('leader auth id counts when the user id list is stale', () {
      final leader = _user(id: 'lead', authID: 'auth-lead');
      final group = _group(leaderAuthIds: ['auth-lead']);

      expect(
        SurveyAccess.canReadReplies(
          actor: leader,
          group: group,
          shareReplies: false,
          isGuest: false,
          authId: 'auth-lead',
        ),
        isTrue,
      );
    });

    test(
        'an area admin who is not a listed leader cannot read while sharing is off',
        () {
      final admin = _user(id: 'admin', isAreaAdmin: true, authID: 'auth-admin');
      final group =
          _group(leaderUserIds: ['lead'], leaderAuthIds: ['auth-lead']);

      expect(
        SurveyAccess.managesCellGroupSurvey(
          actor: admin,
          group: group,
          isGuest: false,
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canReadReplies(
          actor: admin,
          group: group,
          shareReplies: false,
          isGuest: false,
          authId: 'auth-admin',
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canReadReplies(
          actor: admin,
          group: group,
          shareReplies: true,
          isGuest: false,
          authId: 'auth-admin',
        ),
        isTrue,
      );
    });

    test('a listed area admin still reviews while sharing is off', () {
      final admin = _user(id: 'admin', isAreaAdmin: true, authID: 'auth-admin');
      final group = _group(leaderUserIds: ['admin']);

      expect(
        SurveyAccess.canReadReplies(
          actor: admin,
          group: group,
          shareReplies: false,
          isGuest: false,
        ),
        isTrue,
      );
    });

    test('a Leader outside the group reviews only when sharing is on', () {
      final leader = _user(id: 'other', isLeader: true, authID: 'auth-other');
      final group = _group(leaderUserIds: ['lead']);

      expect(
        SurveyAccess.managesCellGroupSurvey(
          actor: leader,
          group: group,
          isGuest: false,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canReadReplies(
          actor: leader,
          group: group,
          shareReplies: false,
          isGuest: false,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canReadReplies(
          actor: leader,
          group: group,
          shareReplies: true,
          isGuest: false,
        ),
        isTrue,
      );
    });

    test('only an active signed-in recipient can answer', () {
      final person = _user(id: 'u1');
      expect(
        SurveyAccess.canAnswer(
          actor: person,
          isGuest: false,
          recipientIds: ['u1'],
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canAnswer(
          actor: person,
          isGuest: false,
          recipientIds: ['other'],
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canAnswer(
          actor: _user(id: 'ph', isPlaceholder: true, authID: ''),
          isGuest: false,
          recipientIds: ['ph'],
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canAnswer(
          actor: _user(id: 'hid', status: UserStatus.hidden),
          isGuest: false,
          recipientIds: ['hid'],
        ),
        isFalse,
      );
    });
  });

  group('survey recipients', () {
    test('default recipients are active linked members, including placeholders',
        () {
      final roster = CellGroupRoster(members: [
        CellGroupRosterMember(userId: 'u1'),
        CellGroupRosterMember(userId: 'ph'),
        CellGroupRosterMember(
          userId: 'old',
          status: CellGroupMemberStatus.inactive,
        ),
        CellGroupRosterMember(displayName: 'Free text'),
        CellGroupRosterMember(userId: 'u1'),
      ]);

      expect(defaultCellGroupSurveyRecipientIds(roster), ['u1', 'ph']);
    });

    test('auth ids skip placeholders and repeat accounts', () {
      final people = {
        'u1': _user(id: 'u1', authID: 'auth-1'),
        'ph': _user(id: 'ph', isPlaceholder: true, authID: ''),
        'u2': _user(id: 'u2', authID: 'auth-1'),
      };

      expect(
        surveyRecipientAuthIds(
          recipientIds: ['u1', 'ph', 'missing', 'u2'],
          userById: (id) => people[id],
        ),
        ['auth-1'],
      );
    });

    test('tally ignores placeholders', () {
      final tally = tallySurveySubmissions(
        recipientIds: ['u1', 'ph', 'u2'],
        isPlaceholder: (id) => id == 'ph',
        isSubmitted: (id) => id == 'u1',
      );
      expect(tally.submitted, 1);
      expect(tally.answerable, 2);
    });

    test('sameStringSet ignores order and blanks', () {
      expect(sameStringSet(['a', 'b'], ['b', '', 'a']), isTrue);
      expect(sameStringSet(['a'], ['a', 'b']), isFalse);
    });
  });
}
