import 'drive_upload_config.dart';

/// What to do with a picked image before it is uploaded.
enum DriveUploadAction {
  /// Larger than [DriveUploadConfig.hardCapBytes].
  reject,

  /// Larger than [DriveUploadConfig.compressAboveBytes], still within the cap.
  compress,

  /// Small enough to upload unchanged.
  passthrough,
}

/// Size rules for the Drive upload. Pure so tests do not load the image plugin.
class DriveUploadPolicy {
  const DriveUploadPolicy._();

  static DriveUploadAction actionForSize(
    int bytes, {
    int hardCapBytes = DriveUploadConfig.hardCapBytes,
    int compressAboveBytes = DriveUploadConfig.compressAboveBytes,
  }) {
    if (bytes > hardCapBytes) return DriveUploadAction.reject;
    if (bytes > compressAboveBytes) return DriveUploadAction.compress;
    return DriveUploadAction.passthrough;
  }
}
