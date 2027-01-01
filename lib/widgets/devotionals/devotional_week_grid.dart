import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/devotional_progress_summary.dart';
import '../../utility/devotional_review.dart';
import '../user_avatar.dart';

/// Shared week grid: people down the side, London dates across.
class DevotionalWeekGrid extends StatelessWidget {
  const DevotionalWeekGrid({
    super.key,
    required this.people,
    required this.dates,
    this.today,
    this.canOpenNotesFor,
    this.onOpenNotes,
    this.onOpenProfile,
  });

  final List<DevotionalReviewPerson> people;
  final List<String> dates;
  final String? today;
  final bool Function(DevotionalReviewPerson person)? canOpenNotesFor;
  final void Function(DevotionalReviewPerson person, String date)? onOpenNotes;
  final void Function(DevotionalReviewPerson person)? onOpenProfile;

  static const double _nameWidth = 148;

  /// Day columns fit **Submitted** on one line, so **Not submitted** wraps
  /// only on the space.
  @visibleForTesting
  static double dayColumnWidth(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.textTheme.bodySmall?.copyWith(
          fontWeight: FontWeight.w600,
        ) ??
        const TextStyle(fontSize: 12, fontWeight: FontWeight.w600);
    final scaler = MediaQuery.textScalerOf(context);
    double measure(String text) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      return painter.width;
    }

    final longest = [
      measure('Submitted'),
      measure('submitted'),
      measure('Draft'),
    ].reduce((a, b) => a > b ? a : b);
    return longest + 16;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final todayIso = today ?? DevotionalLondonDate.todayIso();
    final cellWidth = dayColumnWidth(context);

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _headerRow(l10n, theme, colorScheme, todayIso, cellWidth),
            for (var i = 0; i < people.length; i++)
              _personRow(
                context,
                l10n,
                theme,
                colorScheme,
                people[i],
                todayIso,
                cellWidth,
                striped: i.isOdd,
              ),
          ],
        ),
      ),
    );
  }

  Widget _headerRow(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    String todayIso,
    double cellWidth,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _nameWidth,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
              child: Text(
                l10n.devotionalsReviewPeople,
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          for (final date in dates)
            SizedBox(
              width: cellWidth,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(
                  _dateLabel(l10n, date, todayIso),
                  textAlign: TextAlign.center,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: date == todayIso
                        ? colorScheme.primary
                        : colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _personRow(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    DevotionalReviewPerson person,
    String todayIso,
    double cellWidth, {
    required bool striped,
  }) {
    final name = person.user?.fullname ?? l10n.devotionalsUnknownPerson;
    final canOpen = canOpenNotesFor?.call(person) ?? false;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: striped
            ? colorScheme.surfaceContainerLow.withValues(alpha: 0.35)
            : colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: _nameWidth,
            child: InkWell(
              onTap:
                  onOpenProfile == null ? null : () => onOpenProfile!(person),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                child: Row(
                  children: [
                    if (person.user != null)
                      MyUserAvatar(person.user!, radius: 14)
                    else
                      const SizedBox(width: 28, height: 28),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          for (final date in dates)
            _statusCell(
              l10n: l10n,
              theme: theme,
              colorScheme: colorScheme,
              day: _dayFor(person.summary, date),
              cellWidth: cellWidth,
              onTap: canOpen &&
                      onOpenNotes != null &&
                      _dayFor(person.summary, date).started
                  ? () => onOpenNotes!(person, date)
                  : null,
            ),
        ],
      ),
    );
  }

  Widget _statusCell({
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required DevotionalProgressDay day,
    required double cellWidth,
    required VoidCallback? onTap,
  }) {
    final submitted = day.submitted;
    final started = day.started && !submitted;
    final label = submitted
        ? l10n.devotionalsSubmitted
        : started
            ? l10n.devotionalsDraft
            : l10n.userProfileDevotionalsNotSubmitted;
    final child = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          fontWeight: submitted ? FontWeight.w600 : FontWeight.w500,
          color: submitted
              ? colorScheme.primary
              : started
                  ? colorScheme.onSurface
                  : colorScheme.onSurfaceVariant,
        ),
      ),
    );
    return SizedBox(
      width: cellWidth,
      child: onTap == null
          ? child
          : InkWell(
              onTap: onTap,
              child: child,
            ),
    );
  }

  static DevotionalProgressDay _dayFor(
    DevotionalProgressSummary summary,
    String date,
  ) {
    for (final day in summary.days) {
      if (day.date == date) return day;
    }
    return DevotionalProgressDay(date: date, submitted: false, started: false);
  }

  static String _dateLabel(AppLocalizations l10n, String date, String today) {
    if (date == today) return l10n.devotionalsToday;
    final parsed = DevotionalLondonDate.parseIso(date);
    if (parsed == null) return date;
    return DateFormat.MMMd().format(
      DateTime(parsed.year, parsed.month, parsed.day),
    );
  }
}
