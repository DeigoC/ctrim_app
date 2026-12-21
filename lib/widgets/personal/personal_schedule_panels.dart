import 'package:flutter/material.dart';

import '../../models/event/event_head.dart';
import '../../utility/app_context.dart';
import '../two_column_masonry.dart';
import 'personal_cell_groups_preview_card.dart';
import 'personal_ministry_schedule_preview_card.dart';
import 'personal_schedule_preview_card.dart';

/// My Schedule, Cell Groups, and Ministry Schedule previews on Personal.
class PersonalSchedulePanels extends StatelessWidget {
  const PersonalSchedulePanels({
    super.key,
    required this.appContext,
    required this.extraHeads,
    required this.wide,
    this.onBrowseCellGroups,
  });

  final AppContext appContext;
  final Map<String, EventHead> extraHeads;
  final bool wide;
  final VoidCallback? onBrowseCellGroups;

  @override
  Widget build(BuildContext context) {
    final scheduleCard = PersonalSchedulePreviewCard(
      appContext: appContext,
      extraHeads: extraHeads,
    );
    final cellGroupsCard = PersonalCellGroupsPreviewCard(
      appContext: appContext,
      onBrowseCellGroups: onBrowseCellGroups,
    );
    final ministryCard = PersonalMinistrySchedulePreviewCard(
      appContext: appContext,
    );

    if (wide) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TwoColumnMasonry(
            children: [scheduleCard, cellGroupsCard],
          ),
          const SizedBox(height: 16),
          ministryCard,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        scheduleCard,
        const SizedBox(height: 16),
        cellGroupsCard,
        const SizedBox(height: 16),
        ministryCard,
      ],
    );
  }
}
