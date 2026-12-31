import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/landing_photo_urls.dart';
import 'personal_action_section.dart';

/// Who's Who, Ministry Schedule, and View Ministries.
class PersonalPeopleSection extends StatelessWidget {
  const PersonalPeopleSection({
    super.key,
    required this.appContext,
    required this.layout,
    this.gridColumns = 2,
  });

  final AppContext appContext;
  final PersonalActionLayout layout;
  final int gridColumns;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PersonalActionSection(
      title: l10n.peopleAndTeamsSectionTitle,
      headingPhotoUrl: LandingPhotoUrls.personalPeopleAndTeams,
      actions: _actions(context, l10n),
      layout: layout,
      gridColumns: gridColumns,
    );
  }

  List<PersonalAction> _actions(
    BuildContext context,
    AppLocalizations l10n,
  ) {
    final colorScheme = Theme.of(context).colorScheme;
    final actions = <PersonalAction>[];

    if (!appContext.isCurrentUserGuest) {
      actions.add(
        PersonalAction(
          icon: Icons.people_rounded,
          title: l10n.volunteersMenuTitle,
          subtitle: l10n.volunteersMenuSubtitle,
          onTap: () => AppLinks.openPersonalPeople(context),
          iconColor: colorScheme.secondary,
        ),
      );
      actions.add(
        PersonalAction(
          icon: Icons.groups_rounded,
          title: l10n.teamRota,
          subtitle: l10n.teamRotaSubtitle,
          onTap: () => AppLinks.openPersonalMinistrySchedule(context),
          iconColor: colorScheme.tertiary,
        ),
      );
    }

    actions.add(
      PersonalAction(
        icon: Icons.label_rounded,
        title: l10n.manageUserTagsMenuTitle,
        subtitle: l10n.userTagsBrowseSubtitle,
        onTap: () => AppLinks.openMinistries(context),
        iconColor: colorScheme.primary,
      ),
    );

    return actions;
  }
}
