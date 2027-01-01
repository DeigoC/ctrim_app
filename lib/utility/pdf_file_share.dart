import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a generated PDF to the system share sheet, or a download on web.
abstract final class PdfFileShare {
  /// Returns `share` or `download` after a successful handoff, else null.
  static Future<String?> share({
    required Uint8List bytes,
    required String filename,
    Rect? sharePositionOrigin,
    String? subject,
  }) async {
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: filename,
            ),
          ],
          fileNameOverrides: [filename],
          subject: subject,
          title: subject,
          sharePositionOrigin: kIsWeb ? null : sharePositionOrigin,
          downloadFallbackEnabled: true,
        ),
      );
      return methodForShareResult(
        status: result.status,
        isWeb: kIsWeb,
      );
    } catch (_) {
      return null;
    }
  }

  /// `share_plus` 11.1.0 web reports a finished Web Share or download as
  /// [ShareResultStatus.unavailable]. Native keeps that status as not done.
  @visibleForTesting
  static String? methodForShareResult({
    required ShareResultStatus status,
    required bool isWeb,
  }) {
    if (status == ShareResultStatus.success) {
      return isWeb ? 'download' : 'share';
    }
    if (isWeb && status == ShareResultStatus.unavailable) {
      return 'download';
    }
    return null;
  }
}
