import '../models/post_template.dart';
import '../src/localization/app_localizations.dart';

/// Full weekday name for 1 = Monday … 7 = Sunday.
String weekdayName(final AppLocalizations l10n, final int day) {
  return switch (day) {
    1 => l10n.weekdayMonday,
    2 => l10n.weekdayTuesday,
    3 => l10n.weekdayWednesday,
    4 => l10n.weekdayThursday,
    5 => l10n.weekdayFriday,
    6 => l10n.weekdaySaturday,
    7 => l10n.weekdaySunday,
    _ => '',
  };
}

/// Short weekday chip label for 1 = Monday … 7 = Sunday.
String weekdayShortLabel(final AppLocalizations l10n, final int day) {
  return switch (day) {
    1 => l10n.weekdayMon,
    2 => l10n.weekdayTue,
    3 => l10n.weekdayWed,
    4 => l10n.weekdayThu,
    5 => l10n.weekdayFri,
    6 => l10n.weekdaySat,
    7 => l10n.weekdaySun,
    _ => '',
  };
}

/// Localized “Every Tuesday”, “Every Tuesday & Thursday”, or “Every day”.
///
/// Empty when no valid day is given. Tests keep [everyDaysOfWeekLabel] English.
String localizedEveryDaysOfWeekLabel(
  final AppLocalizations l10n,
  final Iterable<int> daysOfWeek,
) {
  final days = daysOfWeek.where((d) => d >= 1 && d <= 7).toSet().toList()
    ..sort();
  if (days.isEmpty) return '';
  if (days.length == 7) return l10n.everyDay;
  final names = [for (final day in days) weekdayName(l10n, day)];
  if (names.length == 1) return l10n.everyWeekday(names.single);
  return l10n.everyWeekday(
    l10n.everyWeekdaysJoin(
      names.sublist(0, names.length - 1).join(', '),
      names.last,
    ),
  );
}

/// Localized Services / Cell Groups label.
String localizedTemplateCategoryLabel(
  final AppLocalizations l10n,
  final PostTemplateCategory category,
) {
  return category == PostTemplateCategory.cellGroup
      ? l10n.templateCategoryCellGroups
      : l10n.templateCategoryServices;
}
