import 'package:ctrim_app/models/cell_group.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/utility/devotional_access.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final member = User(
    id: 'u1',
    forname: 'Mel',
    surname: 'Member',
    authID: 'auth-1',
  );
  final leader = User(
    id: 'lead-1',
    forname: 'Lee',
    surname: 'Leader',
    authID: 'auth-lead',
    isLeader: true,
  );
  final group = CellGroup(
    id: 'cg-1',
    name: 'Tuesday',
    leaderUserIds: const ['lead-1'],
    leaderAuthIds: const ['auth-lead'],
  );

  test('guests and placeholders stay out', () {
    expect(
      DevotionalAccess.showsJournal(
        guest: true,
        profileActive: true,
        placeholder: false,
      ),
      isFalse,
    );
    expect(
      DevotionalAccess.canStart(
        user: member,
        guest: false,
        belongsToCellGroup: true,
        listedLeader: false,
      ),
      isTrue,
    );
    final placeholder = User(
      id: 'p1',
      forname: 'Pat',
      surname: 'Placeholder',
      isPlaceholder: true,
    );
    expect(
      DevotionalAccess.canStart(
        user: placeholder,
        guest: false,
        belongsToCellGroup: true,
        listedLeader: false,
      ),
      isFalse,
    );
  });

  test('an ordinary member needs a cell group to begin', () {
    expect(
      DevotionalAccess.canStart(
        user: member,
        guest: false,
        belongsToCellGroup: false,
        listedLeader: false,
      ),
      isFalse,
    );
  });

  test('profile progress stays hidden from guests and placeholders', () {
    expect(
      DevotionalAccess.showsProfileProgress(
        guest: true,
        profileActive: true,
        placeholder: false,
      ),
      isFalse,
    );
    expect(
      DevotionalAccess.showsProfileProgress(
        guest: false,
        profileActive: true,
        placeholder: true,
      ),
      isFalse,
    );
    expect(
      DevotionalAccess.showsProfileProgress(
        guest: false,
        profileActive: true,
        placeholder: false,
      ),
      isTrue,
    );
  });

  test('IsLeader and listed leaders may start without a group', () {
    expect(
      DevotionalAccess.canStart(
        user: leader,
        guest: false,
        belongsToCellGroup: false,
        listedLeader: false,
      ),
      isTrue,
    );
    expect(
      DevotionalAccess.isListedLeader(user: leader, groups: [group]),
      isTrue,
    );
  });

  test('listed leaders of current groups and area admins may open notes', () {
    final areaAdmin = User(
      id: 'admin-1',
      forname: 'Ada',
      surname: 'Admin',
      authID: 'auth-admin',
      isLeader: true,
      isAreaAdmin: true,
    );
    expect(
      DevotionalAccess.showsLeaderReview(
        user: member,
        guest: false,
        groups: [group],
      ),
      isFalse,
    );
    expect(
      DevotionalAccess.showsLeaderReview(
        user: leader,
        guest: false,
        groups: [group],
      ),
      isTrue,
    );
    expect(
      DevotionalAccess.canOpenNotes(
        viewer: leader,
        guest: false,
        targetUserId: member.id,
        targetGroups: [group],
      ),
      isTrue,
    );
    expect(
      DevotionalAccess.canOpenNotes(
        viewer: areaAdmin,
        guest: false,
        targetUserId: member.id,
        targetGroups: const [],
      ),
      isTrue,
    );
    final otherLeader = User(
      id: 'lead-2',
      forname: 'Ora',
      surname: 'Other',
      authID: 'auth-other',
      isLeader: true,
    );
    expect(
      DevotionalAccess.canOpenNotes(
        viewer: otherLeader,
        guest: false,
        targetUserId: member.id,
        targetGroups: [group],
      ),
      isFalse,
    );
    expect(
      DevotionalAccess.canOpenNotes(
        viewer: member,
        guest: true,
        targetUserId: 'u2',
        targetGroups: [group],
      ),
      isFalse,
    );
  });

  test('review lists put groups the viewer leads first', () {
    final other = CellGroup(
      id: 'cg-2',
      name: 'Alpha',
      leaderUserIds: const ['someone'],
      leaderAuthIds: const ['auth-someone'],
    );
    final led = CellGroup(
      id: 'cg-3',
      name: 'Zulu',
      leaderUserIds: const ['lead-1'],
      leaderAuthIds: const ['auth-lead'],
    );
    expect(
      DevotionalAccess.reviewGroups(
        viewer: leader,
        catalogue: [other, group, led],
      ).map((item) => item.name),
      ['Tuesday', 'Zulu', 'Alpha'],
    );
  });
}
