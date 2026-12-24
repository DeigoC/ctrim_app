import 'package:ctrim_app/models/event/event_attendance.dart';
import 'package:ctrim_app/models/event/event_head.dart';
import 'package:ctrim_app/models/event/event_metadata.dart';
import 'package:ctrim_app/models/event/event_program.dart';
import 'package:ctrim_app/models/event/lead_speaker.dart';
import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/utility/users_directory.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('guestDirectoryIncludesUser', () {
    test('keeps a linked account', () {
      expect(
        guestDirectoryIncludesUser(authID: 'auth-1', isPlaceholder: false),
        isTrue,
      );
    });

    test('omits placeholders and legacy empty Auth', () {
      expect(
        guestDirectoryIncludesUser(authID: '', isPlaceholder: true),
        isFalse,
      );
      expect(
        guestDirectoryIncludesUser(authID: '', isPlaceholder: false),
        isFalse,
      );
      expect(
        guestDirectoryIncludesUser(authID: 'auth-1', isPlaceholder: true),
        isFalse,
      );
    });
  });

  group('cacheSatisfiesDirectoryRequest', () {
    test('signed-in fetch rejects a slim cache', () {
      expect(
        cacheSatisfiesDirectoryRequest(
          fullDirectory: true,
          cacheComplete: false,
        ),
        isFalse,
      );
    });

    test('guest fetch may use a slim or full cache', () {
      expect(
        cacheSatisfiesDirectoryRequest(
          fullDirectory: false,
          cacheComplete: false,
        ),
        isTrue,
      );
      expect(
        cacheSatisfiesDirectoryRequest(
          fullDirectory: true,
          cacheComplete: true,
        ),
        isTrue,
      );
    });
  });

  group('chunkUserIds', () {
    test('splits ids at the Firestore batch cap', () {
      final ids = [for (var i = 0; i < 31; i++) 'u$i'];
      final chunks = chunkUserIds(ids);
      expect(chunks, hasLength(2));
      expect(chunks.first, hasLength(30));
      expect(chunks.last, ['u30']);
    });

    test('drops blanks and duplicates', () {
      expect(
        chunkUserIds([' a ', '', 'a', 'b']),
        [
          ['a', 'b'],
        ],
      );
    });
  });

  group('missingDirectoryUserIds', () {
    test('returns only ids that are not already in RAM', () {
      final present = User(id: 'u1', forname: 'Ada', surname: 'Bee');
      expect(
        missingDirectoryUserIds(
          ids: ['u1', 'u2', 'u2', ''],
          userById: (id) => id == 'u1' ? present : null,
        ),
        ['u2'],
      );
    });
  });

  group('directoryIncludingUser', () {
    test('keeps the signed-in profile when the fetch omitted it', () {
      final current = User(id: 'u1', forname: 'Cara', surname: 'Bee');
      final other = User(id: 'u2', forname: 'Ada', surname: 'Bee');
      final merged = directoryIncludingUser(
        users: [other],
        current: current,
      );
      expect(merged.map((user) => user.id), ['u2', 'u1']);
      expect(merged.last, same(current));
    });
  });

  group('mergeDirectoryKeepingExtras', () {
    test('keeps on-demand fills that the slim fetch omitted', () {
      final linked = User(
        id: 'u1',
        forname: 'Ada',
        surname: 'Bee',
        authID: 'auth-1',
      );
      final placeholder = User(
        id: 'p1',
        forname: 'Pat',
        surname: 'Kay',
        isPlaceholder: true,
      );
      final merged = mergeDirectoryKeepingExtras(
        fetched: [linked],
        existing: [linked, placeholder],
      );
      expect(merged.map((user) => user.id), ['u1', 'p1']);
    });
  });

  group('directoryUserIdsForPost', () {
    test('collects speakers, staff, schedule, and attendance ids', () {
      final head = EventHead(id: 'post-1', title: 'Sunday')
        ..setLeadSpeakers(const [
          LeadSpeakerSnapshot(uid: 's1', name: 'Ada'),
        ]);
      final metadata = EventMetadata(authorUID: 'author')
        ..contributorUIDs.add('c1');
      final program = EventProgram()
        ..addRole(
          uids: ['r1'],
          title: 'Welcome',
          start: DateTime(2026, 12, 24, 10),
          end: DateTime(2026, 12, 24, 11),
          id: 1,
        );
      final attendance = EventAttendance(expectedUserIds: ['e1'])
        ..addAttendee(AttendeeEntry.user(
          userId: 'a1',
          displayName: 'Ann',
          addedBy: 'author',
        ))
        ..putInterest(InterestedEntry(
          authId: 'auth',
          displayName: 'Ira',
          userId: 'i1',
        ));

      expect(
        directoryUserIdsForPost(
          head: head,
          metadata: metadata,
          program: program,
          attendance: attendance,
        ),
        {'s1', 'author', 'c1', 'r1', 'e1', 'a1', 'i1'},
      );
    });
  });
}
