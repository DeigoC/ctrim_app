import 'package:ctrim_app/src/localization/app_localizations_en.dart';
import 'package:ctrim_app/utility/startup_snippets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('placeholder list mixes at least four verses and quotes', () {
    expect(StartupSnippets.count, greaterThanOrEqualTo(4));
    expect(
      StartupSnippets.kinds.where((kind) => kind == StartupSnippetKind.verse),
      isNotEmpty,
    );
    expect(
      StartupSnippets.kinds.where((kind) => kind == StartupSnippetKind.quote),
      isNotEmpty,
    );
  });

  test('rotation wraps to the first item', () {
    expect(StartupSnippets.nextIndex(0), 1);
    expect(
      StartupSnippets.nextIndex(StartupSnippets.count - 1),
      0,
    );
  });

  test('first snippet waits 2 s and rotation is 5 s', () {
    expect(StartupSnippets.appearAfter, const Duration(seconds: 2));
    expect(StartupSnippets.rotateEvery, const Duration(seconds: 5));
    expect(StartupSnippets.fade, const Duration(milliseconds: 200));
  });

  test('localized placeholders keep body and attribution without a translation',
      () {
    final items = StartupSnippets.placeholders(AppLocalizationsEn());
    expect(items, hasLength(StartupSnippets.count));
    expect(items.map((item) => item.kind), StartupSnippets.kinds);
    expect(items.first.body, 'Placeholder verse one for the opening screen.');
    expect(items.first.attribution, 'Placeholder 1:1');
    expect(
      items.any((item) => item.attribution.toLowerCase().contains('niv')),
      isFalse,
    );
  });
}
