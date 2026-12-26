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
}
