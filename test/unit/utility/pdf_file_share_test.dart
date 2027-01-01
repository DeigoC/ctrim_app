import 'package:ctrim_app/utility/pdf_file_share.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

void main() {
  test('web treats a finished share_plus unavailable handoff as download', () {
    expect(
      PdfFileShare.methodForShareResult(
        status: ShareResultStatus.unavailable,
        isWeb: true,
      ),
      'download',
    );
    expect(
      PdfFileShare.methodForShareResult(
        status: ShareResultStatus.success,
        isWeb: true,
      ),
      'download',
    );
  });

  test('native success is share, and unavailable stays unfinished', () {
    expect(
      PdfFileShare.methodForShareResult(
        status: ShareResultStatus.success,
        isWeb: false,
      ),
      'share',
    );
    expect(
      PdfFileShare.methodForShareResult(
        status: ShareResultStatus.unavailable,
        isWeb: false,
      ),
      isNull,
    );
    expect(
      PdfFileShare.methodForShareResult(
        status: ShareResultStatus.dismissed,
        isWeb: true,
      ),
      isNull,
    );
  });
}
