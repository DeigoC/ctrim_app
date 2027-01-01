import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:http/http.dart' as http;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'app_links.dart';
import 'network_image_helper.dart';
import 'quill_image.dart';

/// Builds a composed PDF from a Quill delta already on the page.
abstract final class QuillPdfExport {
  static const String pictureFailedDefault = 'Picture could not be included';

  /// Overrides image bytes in tests so a missing picture does not hit the network.
  @visibleForTesting
  static Future<Uint8List?> Function(String url)? debugImageFetcher;

  static String journalFilename(String londonDate) =>
      'ctrim-journal-$londonDate.pdf';

  static String postFilename({
    required String title,
    required String postId,
  }) {
    return 'ctrim-post-${_shortTitle(title, fallback: postId)}.pdf';
  }

  static String surveyFilename({
    required String title,
    required String surveyId,
  }) {
    return 'ctrim-survey-${_shortTitle(title, fallback: surveyId)}.pdf';
  }

  static String _shortTitle(String title, {required String fallback}) {
    final slug = title
        .trim()
        .replaceAll(RegExp(r'[\\/:*?"<>|\n\r]+'), '-')
        .replaceAll(RegExp(r'\s+'), '-')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.isEmpty) {
      return fallback;
    }
    return slug.length > 40 ? slug.substring(0, 40) : slug;
  }

  /// Journal PDF is the Quill body as shown: chapter, date, then the sections.
  static Future<Uint8List> journalPdf({
    required List<dynamic> body,
    String pictureFailedMessage = pictureFailedDefault,
  }) {
    return _buildPdf(
      body: body,
      pictureFailedMessage: pictureFailedMessage,
    );
  }

  /// Post PDF: title, permalink, then the About body with formatting kept.
  static Future<Uint8List> postPdf({
    required String title,
    required String postId,
    required List<dynamic> body,
    String pictureFailedMessage = pictureFailedDefault,
  }) {
    return _buildPdf(
      leading: [
        pw.Text(
          title.trim().isEmpty ? postId : title.trim(),
          style: pw.TextStyle(
            fontSize: 22,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
        pw.SizedBox(height: 6),
        pw.UrlLink(
          destination: AppLinks.postUrl(postId),
          child: pw.Text(
            AppLinks.postUrl(postId),
            style: const pw.TextStyle(
              fontSize: 11,
              color: PdfColors.blue800,
              decoration: pw.TextDecoration.underline,
            ),
          ),
        ),
        pw.SizedBox(height: 14),
      ],
      body: body,
      pictureFailedMessage: pictureFailedMessage,
    );
  }

  /// Survey PDF: title, then each question and the submitted answer.
  /// Survey description, due date, share cards, and linked posts stay off.
  static Future<Uint8List> surveyAnswersPdf({
    required String title,
    required String surveyId,
    required List<QuillPdfSurveySection> sections,
    String pictureFailedMessage = pictureFailedDefault,
    String noAnswerMessage = 'No answer',
  }) async {
    final leading = <pw.Widget>[
      pw.Text(
        title.trim().isEmpty ? surveyId : title.trim(),
        style: pw.TextStyle(
          fontSize: 22,
          fontWeight: pw.FontWeight.bold,
        ),
      ),
      pw.SizedBox(height: 14),
    ];
    final body = <pw.Widget>[];
    for (final section in sections) {
      body.add(
        pw.Padding(
          padding: const pw.EdgeInsets.only(top: 8, bottom: 4),
          child: pw.Text(
            _QuillPdfBlocks.builtInFontText(section.prompt),
            style: pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
      );
      if (section.quillBody != null) {
        body.addAll(
          await _QuillPdfBlocks.fromBody(
            section.quillBody!,
            pictureFailedMessage: pictureFailedMessage,
          ),
        );
      } else if (section.noAnswer) {
        body.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Text(
              _QuillPdfBlocks.builtInFontText(noAnswerMessage),
              style: pw.TextStyle(
                fontSize: 12,
                fontStyle: pw.FontStyle.italic,
                color: PdfColors.grey700,
              ),
            ),
          ),
        );
      } else {
        for (final line in section.lines) {
          body.add(
            pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 2),
              child: pw.Text(
                _QuillPdfBlocks.builtInFontText(line),
                style: const pw.TextStyle(fontSize: 12),
              ),
            ),
          );
        }
        body.add(pw.SizedBox(height: 8));
      }
    }
    return _savePdf([...leading, ...body]);
  }

  static Future<Uint8List> _buildPdf({
    List<pw.Widget> leading = const [],
    required List<dynamic> body,
    required String pictureFailedMessage,
  }) async {
    final blocks = await _QuillPdfBlocks.fromBody(
      body,
      pictureFailedMessage: pictureFailedMessage,
    );
    return _savePdf([...leading, ...blocks]);
  }

  static Future<Uint8List> _savePdf(List<pw.Widget> widgets) async {
    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        build: (context) => widgets,
      ),
    );
    return doc.save();
  }

  static Future<Uint8List?> fetchImageBytes(String rawUrl) async {
    final override = debugImageFetcher;
    if (override != null) {
      return override(rawUrl);
    }
    final sanitized = QuillImage.trySanitizeHttpUrl(rawUrl);
    if (sanitized == null) {
      return null;
    }
    final primary = NetworkImageHelper.getImageUrl(sanitized);
    final first = await _getBytes(primary);
    if (first != null) {
      return first;
    }
    if (kIsWeb && primary == sanitized && _isGoogleusercontent(sanitized)) {
      return _getBytes(NetworkImageHelper.corsProxyUrl(sanitized));
    }
    return null;
  }

  static bool _isGoogleusercontent(String url) {
    try {
      final host = Uri.parse(url).host.toLowerCase();
      return host == 'lh3.googleusercontent.com' ||
          host.endsWith('.googleusercontent.com');
    } catch (_) {
      return false;
    }
  }

  static Future<Uint8List?> _getBytes(String url) async {
    try {
      final response = await http.get(Uri.parse(url)).timeout(
            const Duration(seconds: 12),
          );
      if (response.statusCode < 200 || response.statusCode >= 300) {
        return null;
      }
      if (response.bodyBytes.isEmpty) {
        return null;
      }
      return response.bodyBytes;
    } catch (_) {
      return null;
    }
  }
}

/// One survey question and the submitted answer as the answer page shows it.
class QuillPdfSurveySection {
  const QuillPdfSurveySection({
    required this.prompt,
    this.quillBody,
    this.lines = const [],
    this.noAnswer = false,
  });

  final String prompt;
  final List<dynamic>? quillBody;
  final List<String> lines;
  final bool noAnswer;
}

class _InlineSpan {
  const _InlineSpan(this.text, this.attributes);

  final String text;
  final Map<String, dynamic> attributes;
}

class _QuillPdfBlocks {
  static Future<List<pw.Widget>> fromBody(
    List<dynamic> body, {
    required String pictureFailedMessage,
  }) async {
    List<dynamic> ops;
    try {
      final sanitized = QuillImage.sanitizeDeltaImageUrls(body);
      ops = quill.Document.fromJson(_withTrailingNewline(sanitized))
          .toDelta()
          .toJson();
    } catch (_) {
      return const [];
    }

    final widgets = <pw.Widget>[];
    final spans = <_InlineSpan>[];
    var orderedCount = 0;
    String? lastListType;

    void flushLine(Map<String, dynamic> block) {
      final listType = block['list'] as String?;
      if (listType == 'ordered') {
        orderedCount = lastListType == 'ordered' ? orderedCount + 1 : 1;
      } else {
        orderedCount = 0;
      }
      lastListType = listType;
      widgets.add(
        _lineWidget(
          spans: List<_InlineSpan>.from(spans),
          block: block,
          orderedCount: orderedCount,
        ),
      );
      spans.clear();
    }

    for (final raw in ops) {
      if (raw is! Map) {
        continue;
      }
      final insert = raw['insert'];
      final attributes = raw['attributes'] is Map
          ? Map<String, dynamic>.from(raw['attributes'] as Map)
          : <String, dynamic>{};
      if (insert is Map && insert['image'] is String) {
        if (spans.isNotEmpty) {
          flushLine(const {});
        }
        widgets.add(
          await _imageWidget(
            insert['image'] as String,
            pictureFailedMessage: pictureFailedMessage,
          ),
        );
        lastListType = null;
        orderedCount = 0;
        continue;
      }
      if (insert is! String) {
        continue;
      }
      var remaining = insert;
      while (true) {
        final newline = remaining.indexOf('\n');
        if (newline < 0) {
          if (remaining.isNotEmpty) {
            spans.add(_InlineSpan(remaining, attributes));
          }
          break;
        }
        final piece = remaining.substring(0, newline);
        if (piece.isNotEmpty) {
          spans.add(_InlineSpan(piece, attributes));
        }
        flushLine(attributes);
        remaining = remaining.substring(newline + 1);
      }
    }
    if (spans.isNotEmpty) {
      flushLine(const {});
    }
    return widgets;
  }

  static pw.Widget _lineWidget({
    required List<_InlineSpan> spans,
    required Map<String, dynamic> block,
    required int orderedCount,
  }) {
    final header = block['header'];
    final headerLevel = header is int
        ? header
        : header is num
            ? header.toInt()
            : int.tryParse('$header');
    final align = _textAlign(block['align'] as String?);
    final indent =
        block['indent'] is num ? (block['indent'] as num).toInt() : 0;
    final listType = block['list'] as String?;
    final quote = block['blockquote'] == true;
    final code = block['code-block'] == true;

    final children = <pw.InlineSpan>[
      if (listType != null)
        pw.TextSpan(
          text: '${_listLeading(listType, orderedCount)}  ',
          style: pw.TextStyle(
            fontSize: _fontSize(null, headerLevel: headerLevel),
            fontWeight: headerLevel != null && headerLevel > 0
                ? pw.FontWeight.bold
                : pw.FontWeight.normal,
          ),
        ),
      for (final span in spans)
        _textSpan(span, headerLevel: headerLevel, code: code),
    ];
    if (spans.isEmpty && listType == null) {
      return pw.SizedBox(height: headerLevel != null ? 8 : 6);
    }

    pw.Widget line = pw.SizedBox(
      width: double.infinity,
      child: pw.RichText(
        textAlign: align,
        text: pw.TextSpan(children: children),
      ),
    );

    if (quote) {
      line = pw.Container(
        width: double.infinity,
        padding: const pw.EdgeInsets.fromLTRB(10, 4, 8, 4),
        decoration: const pw.BoxDecoration(
          border: pw.Border(
            left: pw.BorderSide(color: PdfColors.blueGrey400, width: 2.5),
          ),
        ),
        child: line,
      );
    } else if (code) {
      line = pw.Container(
        width: double.infinity,
        color: PdfColors.grey200,
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: line,
      );
    }

    final left = (listType != null ? 12.0 : 0.0) + indent * 14.0;
    return pw.Padding(
      padding: pw.EdgeInsets.only(
        left: left,
        top: headerLevel != null ? 8 : 2,
        bottom: headerLevel != null ? 4 : 2,
      ),
      child: line,
    );
  }

  static pw.TextSpan _textSpan(
    _InlineSpan span, {
    required int? headerLevel,
    required bool code,
  }) {
    final attrs = span.attributes;
    final bold =
        attrs['bold'] == true || (headerLevel != null && headerLevel > 0);
    final italic = attrs['italic'] == true;
    final underline = attrs['underline'] == true || attrs['link'] is String;
    final strike = attrs['strike'] == true;
    final href = attrs['link'] is String ? attrs['link'] as String : null;
    final size = _fontSize(attrs['size'], headerLevel: headerLevel);
    final color = _pdfColor(attrs['color']) ??
        (href != null ? PdfColors.blue800 : PdfColors.black);
    final background = _pdfColor(attrs['background']);
    return pw.TextSpan(
      text: builtInFontText(span.text),
      annotation: href == null ? null : pw.AnnotationUrl(href),
      style: pw.TextStyle(
        fontSize: size,
        fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
        fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
        font: code || attrs['code'] == true ? pw.Font.courier() : null,
        decoration: pw.TextDecoration.combine([
          if (underline) pw.TextDecoration.underline,
          if (strike) pw.TextDecoration.lineThrough,
        ]),
        color: color,
        background:
            background == null ? null : pw.BoxDecoration(color: background),
      ),
    );
  }

  static Future<pw.Widget> _imageWidget(
    String rawUrl, {
    required String pictureFailedMessage,
  }) async {
    final bytes = await QuillPdfExport.fetchImageBytes(rawUrl);
    if (bytes != null && _looksLikeImage(bytes)) {
      try {
        return pw.Padding(
          padding: const pw.EdgeInsets.symmetric(vertical: 8),
          child: pw.Center(
            child: pw.Image(
              pw.MemoryImage(bytes),
              fit: pw.BoxFit.contain,
              height: 280,
            ),
          ),
        );
      } catch (_) {
        // Fall through to the missing-picture line.
      }
    }
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      child: pw.Text(
        pictureFailedMessage,
        style: pw.TextStyle(
          fontSize: 11,
          fontStyle: pw.FontStyle.italic,
          color: PdfColors.grey700,
        ),
      ),
    );
  }

  static String _listLeading(String listType, int orderedCount) {
    switch (listType) {
      case 'ordered':
        return '$orderedCount.';
      case 'checked':
        return '[x]';
      case 'unchecked':
        return '[ ]';
      default:
        return '-';
    }
  }

  static pw.TextAlign _textAlign(String? align) {
    switch (align) {
      case 'center':
        return pw.TextAlign.center;
      case 'right':
        return pw.TextAlign.right;
      case 'justify':
        return pw.TextAlign.justify;
      default:
        return pw.TextAlign.left;
    }
  }

  static double _fontSize(dynamic size, {required int? headerLevel}) {
    if (headerLevel == 1) return 22;
    if (headerLevel == 2) return 16;
    if (headerLevel == 3) return 14;
    if (headerLevel != null && headerLevel > 3) return 13;
    if (size == 'small') return 10;
    if (size == 'large') return 16;
    if (size == 'huge') return 20;
    if (size is num) return size.toDouble();
    if (size is String) return double.tryParse(size) ?? 12;
    return 12;
  }

  static List<dynamic> _withTrailingNewline(List<dynamic> body) {
    if (body.isEmpty) {
      return [
        {'insert': '\n'},
      ];
    }
    final last = body.last;
    if (last is Map && last['insert'] is String) {
      final text = last['insert'] as String;
      if (text.endsWith('\n')) {
        return body;
      }
    }
    return [
      ...body,
      {'insert': '\n'},
    ];
  }

  static bool _looksLikeImage(Uint8List bytes) {
    if (bytes.length < 3) {
      return false;
    }
    if (bytes[0] == 0x89 && bytes[1] == 0x50 && bytes[2] == 0x4E) {
      return true;
    }
    if (bytes[0] == 0xFF && bytes[1] == 0xD8) {
      return true;
    }
    if (bytes[0] == 0x47 && bytes[1] == 0x49 && bytes[2] == 0x46) {
      return true;
    }
    if (bytes.length >= 12 &&
        bytes[0] == 0x52 &&
        bytes[1] == 0x49 &&
        bytes[2] == 0x46 &&
        bytes[3] == 0x46) {
      return true;
    }
    return false;
  }

  /// Built-in PDF fonts cannot draw the journal starter ellipsis or similar marks.
  static String builtInFontText(String text) => _builtInFontText(text);

  static String _builtInFontText(String text) {
    return text
        .replaceAll('…', '...')
        .replaceAll('‘', "'")
        .replaceAll('’', "'")
        .replaceAll('“', '"')
        .replaceAll('”', '"')
        .replaceAll('–', '-')
        .replaceAll('—', '-');
  }

  static PdfColor? _pdfColor(dynamic value) {
    if (value is! String) {
      return null;
    }
    var hex = value.trim();
    if (hex.startsWith('#')) {
      hex = hex.substring(1);
    }
    if (hex.length == 6) {
      hex = 'FF$hex';
    }
    if (hex.length != 8) {
      return null;
    }
    final parsed = int.tryParse(hex, radix: 16);
    if (parsed == null) {
      return null;
    }
    return PdfColor.fromInt(parsed);
  }
}
