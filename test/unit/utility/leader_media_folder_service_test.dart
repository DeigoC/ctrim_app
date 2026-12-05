import 'package:ctrim_app/models/user.dart';
import 'package:ctrim_app/utility/leader_media_folder_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('LeaderMediaFolderService.userFolderName', () {
    test('includes the display name and user id', () {
      final user = User(
        id: '42',
        forname: 'Ada',
        surname: 'Lovelace',
      );
      expect(
        LeaderMediaFolderService.userFolderName(user),
        'Ada Lovelace (42)',
      );
    });

    test('falls back when the name is blank', () {
      final user = User(id: '7', forname: '', surname: '');
      expect(LeaderMediaFolderService.userFolderName(user), 'Leader 7');
    });
  });
}
