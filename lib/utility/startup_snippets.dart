import '../src/localization/app_localizations.dart';

/// One opening-cover snippet: body plus an attribution line.
///
/// Verses omit a translation name. Copy is localized; placeholders ship
/// until the product owner supplies the real list.
class StartupSnippet {
  const StartupSnippet({
    required this.kind,
    required this.body,
    required this.attribution,
  });

  final StartupSnippetKind kind;
  final String body;
  final String attribution;
}

enum StartupSnippetKind { verse, quote }

/// Timing and the temporary placeholder list for the opening cover.
class StartupSnippets {
  StartupSnippets._();

  static const Duration appearAfter = Duration(seconds: 2);
  static const Duration rotateEvery = Duration(seconds: 5);
  static const Duration fade = Duration(milliseconds: 200);

  /// Verse / quote mix, in rotation order.
  static const List<StartupSnippetKind> kinds = [
    StartupSnippetKind.verse,
    StartupSnippetKind.quote,
    StartupSnippetKind.verse,
    StartupSnippetKind.quote,
  ];

  static int get count => kinds.length;

  static int nextIndex(int index) {
    if (kinds.isEmpty) return 0;
    return (index + 1) % kinds.length;
  }

  /// Temporary copy so a long open can show a rotation. Do not treat as
  /// product verses or quotes.
  static List<StartupSnippet> placeholders(AppLocalizations l10n) {
    final items = [
      StartupSnippet(
        kind: StartupSnippetKind.verse,
        body: l10n.startupSnippetPlaceholderVerseOne,
        attribution: l10n.startupSnippetPlaceholderVerseOneAttribution,
      ),
      StartupSnippet(
        kind: StartupSnippetKind.quote,
        body: l10n.startupSnippetPlaceholderQuoteOne,
        attribution: l10n.startupSnippetPlaceholderQuoteOneAttribution,
      ),
      StartupSnippet(
        kind: StartupSnippetKind.verse,
        body: l10n.startupSnippetPlaceholderVerseTwo,
        attribution: l10n.startupSnippetPlaceholderVerseTwoAttribution,
      ),
      StartupSnippet(
        kind: StartupSnippetKind.quote,
        body: l10n.startupSnippetPlaceholderQuoteTwo,
        attribution: l10n.startupSnippetPlaceholderQuoteTwoAttribution,
      ),
    ];
    assert(items.length == kinds.length);
    return items;
  }

  static StartupSnippet at(List<StartupSnippet> items, int index) {
    return items[index % items.length];
  }
}
