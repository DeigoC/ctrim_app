import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import 'personal_action_section.dart';

class PersonalAdminSection extends StatelessWidget {
  const PersonalAdminSection({
    super.key,
    required this.appContext,
    required this.onViewTemplates,
    required this.onManageUserLocations,
    required this.onNotificationSchedules,
    required this.onSeasonProgrammes,
    required this.onSharedMediaFolders,
    required this.onManageDevotionals,
  });

  final AppContext appContext;
  final VoidCallback onViewTemplates;
  final VoidCallback onManageUserLocations;
  final VoidCallback onNotificationSchedules;
  final VoidCallback onSeasonProgrammes;
  final VoidCallback onSharedMediaFolders;
  final VoidCallback onManageDevotionals;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final showCatalogAdmin = appContext.currentUser.canManageVolunteers;
    final sectionTitle = showCatalogAdmin ? 'Admin Tools' : 'Leader Tools';

    return PersonalActionSection(
      title: sectionTitle,
      titleIcon: Icons.admin_panel_settings_rounded,
      actions: _adminActions(context, colorScheme),
      layout: PersonalActionLayout.groupedList,
    );
  }

  List<PersonalAction> _adminActions(
      BuildContext context, ColorScheme colorScheme) {
    final l10n = AppLocalizations.of(context)!;
    final actions = <PersonalAction>[];
    if (appContext.currentUser.canManagePostTemplates) {
      actions.add(
        PersonalAction(
          icon: Icons.newspaper_rounded,
          title: 'Post Templates',
          subtitle: 'Create and edit post templates',
          onTap: onViewTemplates,
          iconColor: colorScheme.primary,
        ),
      );
    }
    if (appContext.currentUser.canManageVolunteers) {
      actions.add(
        PersonalAction(
          icon: Icons.folder_shared_outlined,
          title: 'Shared media folders',
          subtitle: 'Services and cell group Drive links',
          onTap: onSharedMediaFolders,
          iconColor: colorScheme.primary,
        ),
      );
      actions.add(
        PersonalAction(
          icon: Icons.location_on_rounded,
          title: l10n.manageUserLocationsMenuTitle,
          subtitle: l10n.manageUserLocationsMenuSubtitle,
          onTap: onManageUserLocations,
          iconColor: colorScheme.primary,
        ),
      );
      actions.add(
        PersonalAction(
          icon: Icons.schedule_send_rounded,
          title: l10n.notificationSchedulesMenuTitle,
          subtitle: l10n.notificationSchedulesMenuSubtitle,
          onTap: onNotificationSchedules,
          iconColor: colorScheme.primary,
        ),
      );
      actions.add(
        PersonalAction(
          icon: Icons.event_repeat_rounded,
          title: l10n.seasonProgrammesMenuTitle,
          subtitle: l10n.seasonProgrammesMenuSubtitle,
          onTap: onSeasonProgrammes,
          iconColor: colorScheme.primary,
        ),
      );
      actions.add(
        PersonalAction(
          icon: Icons.menu_book_outlined,
          title: l10n.devotionalsManageTitle,
          subtitle: l10n.devotionalsManageSubtitle,
          onTap: onManageDevotionals,
          iconColor: colorScheme.primary,
        ),
      );
    }
    return actions;
  }
}
