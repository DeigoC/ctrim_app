import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_links.dart';
import '../../utility/survey_todo_cache.dart';
import 'personal_action_section.dart';

/// Hub entry for surveys assigned to the signed-in person.
///
/// P1 still opens today's answer inbox. P2 replaces that page.
class PersonalSurveysSection extends StatelessWidget {
  const PersonalSurveysSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return ListenableBuilder(
      listenable: SurveyTodoCache.instance,
      builder: (context, _) {
        final count = SurveyTodoCache.instance.count;
        return PersonalActionSection(
          title: l10n.personalSurveysSectionTitle,
          actions: [
            PersonalAction(
              icon: Icons.edit_note_rounded,
              title: l10n.surveysYourSurveys,
              subtitle: l10n.surveysYourSurveysSubtitle,
              onTap: () => AppLinks.openPersonalSurveys(context),
              iconColor: colorScheme.primary,
              trailing: count > 0
                  ? Badge(
                      label: Text('$count'),
                    )
                  : null,
            ),
          ],
          layout: PersonalActionLayout.groupedList,
        );
      },
    );
  }
}
