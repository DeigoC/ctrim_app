import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import '../common/action_sheet.dart';

/// Template editor actions, styled like the create-draft sheet.
class TemplateEditSheet extends StatelessWidget {
  const TemplateEditSheet({
    super.key,
    required this.onEditAbout,
    required this.onAddSchedule,
    required this.onArrangeSchedule,
    required this.onEditMedia,
    required this.canArrange,
  });

  final VoidCallback onEditAbout;
  final VoidCallback onAddSchedule;
  final VoidCallback onArrangeSchedule;
  final VoidCallback onEditMedia;
  final bool canArrange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return ActionSheetShell(
      icon: Icons.edit_note,
      title: l10n.templateEditSheetTitle,
      subtitle: l10n.templateEditSheetSubtitle,
      children: [
        ActionSheetSectionLabel(l10n.postEditContentSection),
        ActionSheetOptionGrid(
          children: [
            ActionSheetOption(
              icon: Icons.article_outlined,
              color: colorScheme.primary,
              title: l10n.postEditAboutTitle,
              subtitle: l10n.templateEditAboutSubtitle,
              onTap: onEditAbout,
            ),
            ActionSheetOption(
              icon: Icons.photo_library_outlined,
              color: colorScheme.primary,
              title: l10n.postEditMediaTitle,
              subtitle: l10n.postEditMediaSubtitle,
              onTap: onEditMedia,
            ),
          ],
        ),
        ActionSheetSectionLabel(l10n.postEditScheduleTitle),
        ActionSheetOptionGrid(
          children: [
            ActionSheetOption(
              icon: Icons.event,
              color: colorScheme.primary,
              title: l10n.postEditAddScheduleTitle,
              subtitle: l10n.postEditAddScheduleSubtitle,
              onTap: onAddSchedule,
            ),
            if (canArrange)
              ActionSheetOption(
                icon: Icons.swap_vert,
                color: colorScheme.primary,
                title: l10n.scheduleArrangeTitle,
                subtitle: l10n.scheduleArrangeSubtitle,
                onTap: onArrangeSchedule,
              ),
          ],
        ),
      ],
    );
  }
}
