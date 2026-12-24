import 'package:flutter_test/flutter_test.dart';

import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/cell_group_roster.dart';
import 'package:ctrim_app/models/survey_request.dart';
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

    test(
        'person answers open only after start, and only when replies are readable',
        () {
      final started = SurveyProgress(
        userId: 'u1',
        updatedAt: DateTime(2026, 12, 23),
      );
      final person = _user(id: 'u1');
      final placeholder = _user(id: 'ph', isPlaceholder: true, authID: '');

      expect(
        SurveyAccess.canOpenPersonAnswers(
          canReadReplies: true,
          person: person,
          progress: started,
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canOpenPersonAnswers(
          canReadReplies: true,
          person: person,
          progress: null,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canOpenPersonAnswers(
          canReadReplies: false,
          person: person,
          progress: started,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canOpenPersonAnswers(
          canReadReplies: true,
          person: placeholder,
          progress: started,
        ),
        isFalse,
      );
    });

    test('create groups are listed leaders and area admins', () {
      final leader = _user(id: 'lead', authID: 'auth-lead');
      final member = _user(id: 'mem', authID: 'auth-mem');
      final admin = _user(id: 'admin', isAreaAdmin: true, authID: 'auth-admin');
      final own = _group(leaderUserIds: ['lead'], leaderAuthIds: ['auth-lead']);
      final other = CellGroup(id: 'cg-2', name: 'Thursday');

      expect(
        SurveyAccess.groupsForSurveyCreate(
          actor: leader,
          groups: [own, other],
          isGuest: false,
          authId: 'auth-lead',
        ).map((g) => g.id),
        ['cg'],
      );
      expect(
        SurveyAccess.canCreateSurvey(
          actor: member,
          groups: [own, other],
          isGuest: false,
          authId: 'auth-mem',
        ),
        isFalse,
      );
      expect(
        SurveyAccess.groupsForSurveyCreate(
          actor: admin,
          groups: [own, other],
          isGuest: false,
          authId: 'auth-admin',
        ).map((g) => g.id),
        ['cg', 'cg-2'],
      );
      expect(
        SurveyAccess.showsSurveyManageLists(
          actor: _user(id: 'other', isLeader: true, authID: 'auth-other'),
          groups: [own],
          isGuest: false,
          authId: 'auth-other',
        ),
        isTrue,
      );
    });

    test('a submitted recipient reads peers only when member sharing is on',
        () {
      final member = _user(id: 'u1', authID: 'auth-1');
      final submittedAt = DateTime(2026, 12, 20);
      final submitted = SurveyProgress(
        userId: 'u2',
        submittedAt: submittedAt,
        updatedAt: submittedAt,
      );
      final draft = SurveyProgress(
        userId: 'u2',
        updatedAt: DateTime(2026, 12, 19),
      );
      final survey = SurveyRequest(
        id: 's',
        cellGroupId: 'cg',
        title: 'Week',
        shareWithMembers: true,
        questions: [SurveyQuestion(id: 'q1', prompt: 'Hi')],
        recipientIds: ['u1', 'u2'],
      );

      expect(
        SurveyAccess.canReadPeerSubmissions(
          actor: member,
          shareWithMembers: true,
          isGuest: false,
          recipientIds: ['u1', 'u2'],
          viewerSubmittedAt: submittedAt,
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canReadPeerSubmissions(
          actor: member,
          shareWithMembers: true,
          isGuest: false,
          recipientIds: ['u1', 'u2'],
          viewerSubmittedAt: null,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canReadPeerSubmissions(
          actor: member,
          shareWithMembers: false,
          isGuest: false,
          recipientIds: ['u1', 'u2'],
          viewerSubmittedAt: submittedAt,
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canOpenPeerPersonAnswers(
          canReadPeerSubmissions: true,
          person: _user(id: 'u2'),
          survey: survey,
          progress: submitted,
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canOpenPeerPersonAnswers(
          canReadPeerSubmissions: true,
          person: _user(id: 'u2'),
          survey: survey,
          progress: draft,
        ),
        isFalse,
      );
    });

    test('reviewers and managers may preview the answer form', () {
      final leader = _user(id: 'lead', authID: 'auth-lead');
      final admin = _user(id: 'admin', isAreaAdmin: true, authID: 'auth-admin');
      final outsider = _user(id: 'other', isLeader: true, authID: 'auth-other');
      final group = _group(
        leaderUserIds: ['lead'],
        leaderAuthIds: ['auth-lead'],
      );

      expect(
        SurveyAccess.canPreviewAnswerForm(
          actor: leader,
          group: group,
          shareReplies: false,
          isGuest: false,
          authId: 'auth-lead',
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canPreviewAnswerForm(
          actor: admin,
          group: group,
          shareReplies: false,
          isGuest: false,
          authId: 'auth-admin',
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canPreviewAnswerForm(
          actor: outsider,
          group: group,
          shareReplies: false,
          isGuest: false,
          authId: 'auth-other',
        ),
        isFalse,
      );
      expect(
        SurveyAccess.canPreviewAnswerForm(
          actor: outsider,
          group: group,
          shareReplies: true,
          isGuest: false,
          authId: 'auth-other',
        ),
        isTrue,
      );
      expect(
        SurveyAccess.canPreviewAnswerForm(
          actor: leader,
          group: group,
          shareReplies: false,
          isGuest: true,
          authId: 'auth-lead',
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
