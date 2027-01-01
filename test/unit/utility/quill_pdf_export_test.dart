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

  test('survey filename strips path characters and falls back to the id', () {
    expect(
      QuillPdfExport.surveyFilename(
        title: 'Cell / night',
        surveyId: 'survey-1',
      ),
      'ctrim-survey-Cell-night.pdf',
    );
    expect(
      QuillPdfExport.surveyFilename(title: '   ', surveyId: 'survey-1'),
      'ctrim-survey-survey-1.pdf',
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

  test('a composed survey answers fixture yields a PDF', () async {
    final bytes = await QuillPdfExport.surveyAnswersPdf(
      title: 'Cell night',
      surveyId: 'survey-1',
      sections: const [
        QuillPdfSurveySection(
          prompt: 'Which night?',
          lines: ['Tuesday, Thursday'],
        ),
        QuillPdfSurveySection(
          prompt: 'Rank the evenings',
          lines: ['1. Tuesday', '2. Thursday'],
        ),
        QuillPdfSurveySection(
          prompt: 'Anything else?',
          noAnswer: true,
        ),
        QuillPdfSurveySection(
          prompt: 'What stayed with you?',
          quillBody: [
            {'insert': 'A quiet song'},
            {
              'insert': '\n',
              'attributes': {'header': 3},
            },
          ],
        ),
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
