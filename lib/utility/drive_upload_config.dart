/// Compile-time settings for the Apps Script image upload web app.
///
/// Pass them with `--dart-define=DRIVE_UPLOAD_URL=…` and
/// `--dart-define=DRIVE_UPLOAD_SECRET=…`. Empty values hide Upload photo.
/// The secret is compiled into the web app; it is not a server-side secret.
class DriveUploadConfig {
  const DriveUploadConfig._();

  static const String webAppUrl = String.fromEnvironment('DRIVE_UPLOAD_URL');
  static const String secret = String.fromEnvironment('DRIVE_UPLOAD_SECRET');

  /// Original files larger than this are refused before compression.
  static const int hardCapBytes = 15 * 1024 * 1024;

  /// Original files larger than this are resized before upload.
  static const int compressAboveBytes = 500 * 1024;

  static const int maxEdgePx = 1600;
  static const int jpegQuality = 80;

  static bool get isConfigured =>
      webAppUrl.trim().isNotEmpty && secret.trim().isNotEmpty;
}
