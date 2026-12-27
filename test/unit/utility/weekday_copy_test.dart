import 'package:ctrim_app/src/localization/app_localizations.dart';
import 'package:ctrim_app/utility/weekday_copy.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppLocalizations l10n;

  setUpAll(() async {
    l10n = await AppLocalizations.delegate.load(const Locale('en'));
  });

  group('localizedEveryDaysOfWeekLabel', () {
    test('joins names in weekday order', () {
      expect(localizedEveryDaysOfWeekLabel(l10n, [2]), 'Every Tuesday');
      expect(
        localizedEveryDaysOfWeekLabel(l10n, [4, 2]),
        'Every Tuesday & Thursday',
      );
      expect(
        localizedEveryDaysOfWeekLabel(l10n, [5, 1, 3]),
        'Every Monday, Wednesday & Friday',
      );
    });

    test('says every day for all seven and nothing for none', () {
      expect(
        localizedEveryDaysOfWeekLabel(l10n, [1, 2, 3, 4, 5, 6, 7]),
        'Every day',
      );
      expect(localizedEveryDaysOfWeekLabel(l10n, const []), '');
    });
  });

  test('short weekday chips stay Mon–Sun in English', () {
    expect(
      [for (var day = 1; day <= 7; day++) weekdayShortLabel(l10n, day)],
      ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    );
  });

  test('weeks slider uses week for one and weeks otherwise', () {
    expect(l10n.bulkCreateWeeksSlider(1), '1 week');
    expect(l10n.bulkCreateWeeksSlider(2), '2 weeks');
  });
}
