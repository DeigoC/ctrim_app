import 'package:ctrim_app/widgets/common/app_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppDialogMessageLayout', () {
    test('looksLikeList detects bullets and numbers', () {
      expect(AppDialogMessageLayout.looksLikeList('Just a sentence.'), isFalse);
      expect(
        AppDialogMessageLayout.looksLikeList(
          'Intro.\n\n• One\n• Two',
        ),
        isTrue,
      );
      expect(
        AppDialogMessageLayout.looksLikeList('Steps\n1. First\n2. Second'),
        isTrue,
      );
    });

    test('parse keeps intro left and hanging bullets', () {
      final blocks = AppDialogMessageLayout.parse(
        'These photos and videos appear on the post card.\n\n'
        '• The first image is the cover\n'
        '• Drag the handle, or use Earlier and Later, to change the order\n'
        '• Up to 4 items',
      );

      expect(blocks.map((b) => b.type).toList(), [
        AppDialogMessageKind.paragraph,
        AppDialogMessageKind.gap,
        AppDialogMessageKind.bullet,
        AppDialogMessageKind.bullet,
        AppDialogMessageKind.bullet,
      ]);
      expect(blocks.first.text,
          'These photos and videos appear on the post card.');
      expect(blocks[2].text, 'The first image is the cover');
    });

    test('parse promotes short headers before lists', () {
      final blocks = AppDialogMessageLayout.parse(
        'Supported sources\n'
        '• Direct HTTPS URLs\n'
        '• Google Drive public links\n\n'
        'Tips\n'
        '1. Upload the file\n'
        '2. Copy the link',
      );

      expect(blocks[0].type, AppDialogMessageKind.section);
      expect(blocks[0].text, 'Supported sources');
      expect(blocks[1].type, AppDialogMessageKind.bullet);
      expect(
        blocks.map((b) => b.type).contains(AppDialogMessageKind.section),
        isTrue,
      );
      expect(
        blocks.where((b) => b.type == AppDialogMessageKind.numbered).length,
        2,
      );
    });
  });
}
