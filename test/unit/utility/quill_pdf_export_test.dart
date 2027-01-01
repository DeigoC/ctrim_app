import 'dart:typed_data';

import 'package:ctrim_app/utility/devotional_journal_template.dart';
import 'package:ctrim_app/utility/quill_pdf_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    QuillPdfExport.debugImageFetcher = (_) async => null;
  });

  tearDown(() {
    QuillPdfExport.debugImageFetcher = null;
  });

  void expectPdf(Uint8List bytes) {
    expect(bytes.length, greaterThan(4));
    expect(String.fromCharCodes(bytes.take(4)), '%PDF');
  }

  test('journal filename uses the London date only', () {
    expect(
      QuillPdfExport.journalFilename('2027-01-01'),
      'ctrim-journal-2027-01-01.pdf',
    );
  });

  test('post filename strips path characters and falls back to the id', () {
    expect(
      QuillPdfExport.postFilename(title: 'Sunday / Gathering', postId: 'abc'),
      'ctrim-post-Sunday-Gathering.pdf',
    );
    expect(
      QuillPdfExport.postFilename(title: '   ', postId: 'abc'),
      'ctrim-post-abc.pdf',
    );
  });

  test('a heading and list fixture yields a PDF', () async {
    final bytes = await QuillPdfExport.journalPdf(
      body: [
        {'insert': 'Welcome'},
        {
          'insert': '\n',
          'attributes': {'header': 1},
        },
        {'insert': 'Bring a friend'},
        {
          'insert': '\n',
          'attributes': {'list': 'bullet'},
        },
        {'insert': 'Stay for tea'},
        {
          'insert': '\n',
          'attributes': {'list': 'checked'},
        },
      ],
    );
    expectPdf(bytes);
  });

  test('a centred chapter and right-aligned date fixture yields a PDF',
      () async {
    final bytes = await QuillPdfExport.journalPdf(
      body: DevotionalJournalTemplate.defaultJson(
        date: '2027-01-01',
        chapter: 'John 13',
      ),
    );
    expectPdf(bytes);
  });

  test('a missing image still yields a PDF', () async {
    final bytes = await QuillPdfExport.postPdf(
      title: 'Sunday',
      postId: 'abc',
      body: [
        {
          'insert': {'image': 'https://example.invalid/missing.jpg'},
        },
        {'insert': 'Caption\n'},
      ],
    );
    expectPdf(bytes);
  });

  test('an empty post About still yields a PDF', () async {
    final bytes = await QuillPdfExport.postPdf(
      title: '',
      postId: 'abc',
      body: [
        {'insert': '\n'},
      ],
    );
    expectPdf(bytes);
  });
}
