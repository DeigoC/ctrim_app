import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_links.dart';
import 'personal_action_section.dart';

/// Hub entry for the Personal devotionals journal.
class PersonalDevotionalsSection extends StatelessWidget {
  const PersonalDevotionalsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return PersonalActionSection(
      title: l10n.personalDevotionalsSectionTitle,
      actions: [
        PersonalAction(
          icon: Icons.menu_book_outlined,
          title: l10n.devotionalsTitle,
          subtitle: l10n.devotionalsHomeSubtitle,
          onTap: () => AppLinks.openPersonalDevotionals(context),
          iconColor: colorScheme.primary,
        ),
      ],
      layout: PersonalActionLayout.groupedList,
    );
  }
}
