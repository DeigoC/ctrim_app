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
      if (result.status == ShareResultStatus.success) {
        return kIsWeb ? 'download' : 'share';
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
