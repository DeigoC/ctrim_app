import 'package:ctrim_app/models/leader_media_folders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LeaderMediaFolders', () {
    group('monthKey', () {
      test('formats yyyy-mm with a padded month', () {
        expect(
          LeaderMediaFolders.monthKey(DateTime(2026, 3, 5)),
          '2026-03',
        );
        expect(
          LeaderMediaFolders.monthKey(DateTime(2026, 12, 1)),
          '2026-12',
        );
      });
    });

    group('fromMap / toJson', () {
      test('round-trips user and month folder ids', () {
        final folders = LeaderMediaFolders.fromMap('u1', {
          'UserFolderId': 'user-drive-id',
          'MonthFolderIds': {
            '2026-12': 'month-drive-id',
            '2026-11': 'older-month-id',
          },
        });

        expect(folders.userId, 'u1');
        expect(folders.userFolderId, 'user-drive-id');
        expect(folders.hasUserFolder, isTrue);
        expect(folders.monthFolderId('2026-12'), 'month-drive-id');
        expect(folders.monthFolderId('2026-10'), isNull);
        expect(folders.toJson(), {
          'UserFolderId': 'user-drive-id',
          'MonthFolderIds': {
            '2026-12': 'month-drive-id',
            '2026-11': 'older-month-id',
          },
        });
      });

      test('treats a missing document as empty folders for that user', () {
        final folders = LeaderMediaFolders.fromMap('u2', {});
        expect(folders.hasUserFolder, isFalse);
        expect(folders.monthFolderIds, isEmpty);
        expect(folders.toJson(), {
          'UserFolderId': '',
          'MonthFolderIds': <String, String>{},
        });
      });

      test('drops blank month keys and ids', () {
        final folders = LeaderMediaFolders.fromMap('u3', {
          'UserFolderId': '  root  ',
          'MonthFolderIds': {
            '2026-12': '  mid  ',
            '': 'skip',
            '2026-11': '',
          },
        });
        expect(folders.userFolderId, 'root');
        expect(folders.monthFolderIds, {'2026-12': 'mid'});
      });
    });

    group('withUserFolder / withMonthFolder', () {
      test('copies prior month ids when the user folder is set', () {
        final base = LeaderMediaFolders(
          userId: 'u1',
          monthFolderIds: const {'2026-11': 'old'},
        );
        final next = base.withUserFolder('user-folder');
        expect(next.userFolderId, 'user-folder');
        expect(next.monthFolderId('2026-11'), 'old');
      });

      test('lists month folders newest first and prefers the open month', () {
        final folders = LeaderMediaFolders(
          userId: 'u1',
          userFolderId: 'user-folder',
          monthFolderIds: const {
            '2026-09': 'sep',
            '2026-12': 'dec',
            '2025-12': 'old-dec',
          },
        );
        expect(
          folders.monthFolderIdsNewestFirst(),
          ['dec', 'sep', 'old-dec'],
        );
        expect(
          folders.monthFolderIdsNewestFirst(preferredId: 'sep'),
          ['sep', 'dec', 'old-dec'],
        );
        expect(
          folders.monthFolderIdsNewestFirst(preferredId: 'missing'),
          ['missing', 'dec', 'sep', 'old-dec'],
        );
      });

      test('adds a month folder without clearing others', () {
        final base = LeaderMediaFolders(
          userId: 'u1',
          userFolderId: 'user-folder',
          monthFolderIds: const {'2026-11': 'old'},
        );
        final next = base.withMonthFolder(
          monthKey: '2026-12',
          folderId: 'new-month',
        );
        expect(next.monthFolderIds, {
          '2026-11': 'old',
          '2026-12': 'new-month',
        });
      });
    });
  });
}
