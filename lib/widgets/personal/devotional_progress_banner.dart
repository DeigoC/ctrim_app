import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/devotional_progress_summary.dart';

/// Signed-in profile banner: submitted / not submitted by day. No note text.
class DevotionalProgressBanner extends StatelessWidget {
  const DevotionalProgressBanner({
    super.key,
    required this.summary,
    this.onOpenJournal,
    this.onOpenDay,
  });

  final DevotionalProgressSummary summary;
  final VoidCallback? onOpenJournal;
  final void Function(DevotionalProgressDay day)? onOpenDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final submitted = summary.submittedCount > 0;
    final today = DevotionalLondonDate.todayIso();
    final title = submitted
        ? l10n.userProfileDevotionalsSubmittedCount(
            summary.submittedCount,
            summary.totalDays,
          )
        : l10n.userProfileDevotionalsNoneSubmitted;

    final body = DecoratedBox(
      decoration: BoxDecoration(
        color: submitted
            ? colorScheme.primary.withValues(alpha: 0.08)
            : colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  submitted
                      ? Icons.check_circle_outline
                      : Icons.menu_book_outlined,
                  color: submitted
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: submitted
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final day in summary.days)
                  _DayChip(
                    day: day,
                    today: today,
                    l10n: l10n,
                    onTap: onOpenDay != null && day.started
                        ? () => onOpenDay!(day)
                        : null,
                  ),
              ],
            ),
          ],
        ),
      ),
    );

    if (onOpenJournal == null || onOpenDay != null) return body;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpenJournal,
        borderRadius: BorderRadius.circular(16),
        child: body,
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({
    required this.day,
    required this.today,
    required this.l10n,
    this.onTap,
  });

  final DevotionalProgressDay day;
  final String today;
  final AppLocalizations l10n;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final parsed = DevotionalLondonDate.parseIso(day.date);
    final dateLabel = day.date == today
        ? l10n.devotionalsToday
        : parsed == null
            ? day.date
            : DateFormat.MMMd().format(
                DateTime(parsed.year, parsed.month, parsed.day),
              );
    final status = day.submitted
        ? l10n.devotionalsSubmitted
        : l10n.userProfileDevotionalsNotSubmitted;

    final chip = DecoratedBox(
      decoration: BoxDecoration(
        color: day.submitted
            ? colorScheme.primary.withValues(alpha: 0.12)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          children: [
            Text(
              dateLabel,
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              status,
              style: theme.textTheme.bodySmall?.copyWith(
                color: day.submitted
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
    if (onTap == null) return chip;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: chip,
      ),
    );
  }
}
