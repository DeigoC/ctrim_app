import 'package:ctrim_app/utility/drive_upload_config.dart';
import 'package:ctrim_app/utility/drive_upload_policy.dart';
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
}
