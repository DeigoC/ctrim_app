import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/catalog/volunteer_locations.dart';
import '../../utility/team_rota.dart';

/// One Ministry Schedule event: agenda row that opens the day schedule.
class TeamRotaPostCard extends StatelessWidget {
  const TeamRotaPostCard({
    super.key,
    required this.post,
    required this.onViewSchedule,
  });

  final TeamRotaPost post;
  final VoidCallback onViewSchedule;

  static final DateFormat _eventDateFormat = DateFormat('EEE d MMM');

  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => (c.usersEpoch, c.catalogsEpoch));
    final currentUserId = context.select((AppContext c) => c.currentUser.id);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final dateLabel = post.head.eventDate != null
        ? _eventDateFormat.format(post.head.eventDate!)
        : l10n.personalScheduleDateTbc;
    final gapCount = TeamRotaQuery.unassignedCount(post);
    final serving = TeamRotaQuery.viewerIsServing(post, currentUserId);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onViewSchedule,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        dateLabel,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        post.head.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (post.head.location.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          VolunteerLocations.normalizePostLocation(
                            post.head.location,
                          ),
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                      if (gapCount > 0 || serving) ...[
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            if (gapCount > 0)
                              Text(
                                l10n.teamRotaCardGaps(gapCount),
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.error,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            if (serving)
                              Text(
                                l10n.teamRotaYoureServing,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
