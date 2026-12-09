import 'package:ctrim_app/utility/drive_upload_config.dart';
import 'package:ctrim_app/utility/drive_upload_policy.dart';
import 'package:ctrim_app/utility/drive_upload_service.dart';
import 'package:ctrim_app/utility/leader_drive_media_access.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const cap = DriveUploadConfig.hardCapBytes;
  const compressAbove = DriveUploadConfig.compressAboveBytes;

  group('DriveUploadPolicy.actionForSize', () {
    test('rejects files over 15 MB', () {
      expect(
        DriveUploadPolicy.actionForSize(cap + 1),
        DriveUploadAction.reject,
      );
    });

    test('compresses files over 500 KB up to the cap', () {
      expect(
        DriveUploadPolicy.actionForSize(compressAbove + 1),
        DriveUploadAction.compress,
      );
      expect(
        DriveUploadPolicy.actionForSize(cap),
        DriveUploadAction.compress,
      );
    });

    test('keeps files at or under 500 KB', () {
      expect(
        DriveUploadPolicy.actionForSize(0),
        DriveUploadAction.passthrough,
      );
      expect(
        DriveUploadPolicy.actionForSize(compressAbove),
        DriveUploadAction.passthrough,
      );
    });
  });

  group('personalDrivePhotosEnabled', () {
    test('a signed-in person uses their folder on any post', () {
      expect(
        personalDrivePhotosEnabled(
          driveConfigured: true,
          isGuest: false,
          userId: 'u1',
        ),
        isTrue,
      );
    });

    test('guests and unconfigured builds stay on paste or the shared folder',
        () {
      expect(
        personalDrivePhotosEnabled(
          driveConfigured: false,
          isGuest: false,
          userId: 'u1',
        ),
        isFalse,
      );
      expect(
        personalDrivePhotosEnabled(
          driveConfigured: true,
          isGuest: true,
          userId: 'u1',
        ),
        isFalse,
      );
      expect(
        personalDrivePhotosEnabled(
          driveConfigured: true,
          isGuest: false,
          userId: '  ',
        ),
        isFalse,
      );
    });
  });

  group('mergeDriveExistingImages', () {
    test('keeps one copy of a URL and sorts newest first', () {
      final older = DateTime.utc(2026, 11, 1);
      final newer = DateTime.utc(2026, 12, 2);
      final merged = mergeDriveExistingImages([
        const DriveExistingImage(
          fileId: 'a',
          name: 'older',
          url: 'https://lh3.googleusercontent.com/d/a',
          createdTime: null,
        ),
        DriveExistingImage(
          fileId: 'b',
          name: 'nov',
          url: 'https://lh3.googleusercontent.com/d/b',
          createdTime: older,
        ),
        DriveExistingImage(
          fileId: 'c',
          name: 'dec',
          url: 'https://lh3.googleusercontent.com/d/c',
          createdTime: newer,
        ),
        DriveExistingImage(
          fileId: 'b2',
          name: 'nov-again',
          url: 'https://lh3.googleusercontent.com/d/b',
          createdTime: older,
        ),
      ]);
      expect(merged.map((image) => image.fileId).toList(), ['c', 'b', 'a']);
    });
  });
}
