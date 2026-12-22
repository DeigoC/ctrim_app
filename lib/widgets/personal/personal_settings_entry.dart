import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import 'personal_action_section.dart';

/// One hub row that opens the Personal Settings page.
class PersonalSettingsEntry extends StatelessWidget {
  const PersonalSettingsEntry({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    context.select((AppContext c) => c.sessionEpoch);
    final isGuest = context.read<AppContext>().isCurrentUserGuest;

    return PersonalActionSection(
      title: l10n.personalSettingsPageTitle,
      titleIcon: Icons.settings_outlined,
      actions: [
        PersonalAction(
          icon: Icons.settings_outlined,
          title: l10n.personalSettingsPageTitle,
          subtitle: isGuest
              ? l10n.personalSettingsEntryGuestSubtitle
              : l10n.personalSettingsEntrySubtitle,
          onTap: () => AppLinks.openPersonalSettings(context),
          iconColor: colorScheme.tertiary,
        ),
      ],
      layout: PersonalActionLayout.groupedList,
    );
  }
}
