import 'package:ctrim_app/utility/schedule_role_sync_dirty.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ScheduleRoleSyncDirty.fingerprint', () {
    test('is stable under role and expected reordering', () {
      final a = ScheduleRoleSyncDirty.fingerprint(
        eventDate: DateTime.utc(2026, 6, 15, 10),
        finishTime: DateTime.utc(2026, 6, 15, 12),
        roles: [
          {
            'id': 2,
            'title': 'B',
            'standing': false,
            'start': DateTime.utc(2026, 6, 15, 11),
            'end': DateTime.utc(2026, 6, 15, 11, 30),
            'uids': ['u-2', 'u-1'],
          },
          {
            'id': 1,
            'title': 'A',
            'standing': true,
            'start': null,
            'end': null,
            'uids': ['u-3'],
          },
        ],
        expectedUserIds: const ['b', 'a'],
      );
      final b = ScheduleRoleSyncDirty.fingerprint(
        eventDate: DateTime.utc(2026, 6, 15, 10),
        finishTime: DateTime.utc(2026, 6, 15, 12),
        roles: [
          {
            'id': 1,
            'title': 'A',
            'standing': true,
            'start': null,
            'end': null,
            'uids': ['u-3'],
          },
          {
            'id': 2,
            'title': 'B',
            'standing': false,
            'start': DateTime.utc(2026, 6, 15, 11),
            'end': DateTime.utc(2026, 6, 15, 11, 30),
            'uids': ['u-1', 'u-2'],
          },
        ],
        expectedUserIds: const ['a', 'b'],
      );
      expect(a, b);
    });

    test('changes when event time, role clocks, title, or assignees move', () {
      final base = ScheduleRoleSyncDirty.fingerprint(
        eventDate: DateTime.utc(2026, 6, 15, 10),
        finishTime: DateTime.utc(2026, 6, 15, 12),
        roles: [
          {
            'id': 1,
            'title': 'Host',
            'standing': false,
            'start': DateTime.utc(2026, 6, 15, 10),
            'end': DateTime.utc(2026, 6, 15, 11),
            'uids': ['u-1'],
          },
        ],
        expectedUserIds: const ['u-2'],
      );

      expect(
        ScheduleRoleSyncDirty.fingerprint(
          eventDate: DateTime.utc(2026, 6, 15, 11),
          finishTime: DateTime.utc(2026, 6, 15, 12),
          roles: [
            {
              'id': 1,
              'title': 'Host',
              'standing': false,
              'start': DateTime.utc(2026, 6, 15, 10),
              'end': DateTime.utc(2026, 6, 15, 11),
              'uids': ['u-1'],
            },
          ],
          expectedUserIds: const ['u-2'],
        ),
        isNot(base),
      );

      expect(
        ScheduleRoleSyncDirty.fingerprint(
          eventDate: DateTime.utc(2026, 6, 15, 10),
          finishTime: DateTime.utc(2026, 6, 15, 12),
          roles: [
            {
              'id': 1,
              'title': 'Host',
              'standing': false,
              'start': DateTime.utc(2026, 6, 15, 10, 15),
              'end': DateTime.utc(2026, 6, 15, 11),
              'uids': ['u-1'],
            },
          ],
          expectedUserIds: const ['u-2'],
        ),
        isNot(base),
      );

      expect(
        ScheduleRoleSyncDirty.fingerprint(
          eventDate: DateTime.utc(2026, 6, 15, 10),
          finishTime: DateTime.utc(2026, 6, 15, 12),
          roles: [
            {
              'id': 1,
              'title': 'Emcee',
              'standing': false,
              'start': DateTime.utc(2026, 6, 15, 10),
              'end': DateTime.utc(2026, 6, 15, 11),
              'uids': ['u-1'],
            },
          ],
          expectedUserIds: const ['u-2'],
        ),
        isNot(base),
      );

      expect(
        ScheduleRoleSyncDirty.fingerprint(
          eventDate: DateTime.utc(2026, 6, 15, 10),
          finishTime: DateTime.utc(2026, 6, 15, 12),
          roles: [
            {
              'id': 1,
              'title': 'Host',
              'standing': false,
              'start': DateTime.utc(2026, 6, 15, 10),
              'end': DateTime.utc(2026, 6, 15, 11),
              'uids': ['u-9'],
            },
          ],
          expectedUserIds: const ['u-2'],
        ),
        isNot(base),
      );
    });

    test('ignores role detail and for_guests', () {
      Map<String, dynamic> role({required String detail, required bool guests}) =>
          {
            'id': 1,
            'title': 'Host',
            'standing': false,
            'detail': detail,
            'for_guests': guests,
            'start': DateTime.utc(2026, 6, 15, 10),
            'end': DateTime.utc(2026, 6, 15, 11),
            'uids': ['u-1'],
          };

      final a = ScheduleRoleSyncDirty.fingerprint(
        eventDate: DateTime.utc(2026, 6, 15, 10),
        finishTime: null,
        roles: [role(detail: 'By Sam', guests: true)],
        expectedUserIds: const [],
      );
      final b = ScheduleRoleSyncDirty.fingerprint(
        eventDate: DateTime.utc(2026, 6, 15, 10),
        finishTime: null,
        roles: [role(detail: 'By Pat', guests: false)],
        expectedUserIds: const [],
      );
      expect(a, b);
    });
  });

  group('ScheduleRoleSyncDirty.needsUpdateSync', () {
    test('false when undated even if fingerprints differ', () {
      expect(
        ScheduleRoleSyncDirty.needsUpdateSync(
          eventDate: null,
          baselineFingerprint: 'a',
          currentFingerprint: 'b',
        ),
        isFalse,
      );
    });

    test('true only when dated and fingerprint moved', () {
      final date = DateTime.utc(2026, 6, 15);
      expect(
        ScheduleRoleSyncDirty.needsUpdateSync(
          eventDate: date,
          baselineFingerprint: 'same',
          currentFingerprint: 'same',
        ),
        isFalse,
      );
      expect(
        ScheduleRoleSyncDirty.needsUpdateSync(
          eventDate: date,
          baselineFingerprint: 'before',
          currentFingerprint: 'after',
        ),
        isTrue,
      );
    });
  });

  group('ScheduleRoleSyncDirty.needsInitialSync', () {
    test('false when undated or nobody assigned', () {
      expect(
        ScheduleRoleSyncDirty.needsInitialSync(
          eventDate: null,
          roles: [
            {
              'id': 1,
              'title': 'Host',
              'uids': ['u-1'],
            },
          ],
          expectedUserIds: const ['u-2'],
        ),
        isFalse,
      );
      expect(
        ScheduleRoleSyncDirty.needsInitialSync(
          eventDate: DateTime.utc(2026, 6, 15),
          roles: [
            {'id': 1, 'title': 'Host', 'uids': <String>[]},
          ],
          expectedUserIds: const [],
        ),
        isFalse,
      );
    });

    test('true for dated post with assignees or expected attendees', () {
      final date = DateTime.utc(2026, 6, 15);
      expect(
        ScheduleRoleSyncDirty.needsInitialSync(
          eventDate: date,
          roles: [
            {
              'id': 1,
              'title': 'Host',
              'uids': ['u-1'],
            },
          ],
          expectedUserIds: const [],
        ),
        isTrue,
      );
      expect(
        ScheduleRoleSyncDirty.needsInitialSync(
          eventDate: date,
          roles: const [],
          expectedUserIds: const ['u-2'],
        ),
        isTrue,
      );
    });
  });
}
