import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/landing_photo_urls.dart';
import '../../utility/survey_access.dart';
import '../../utility/survey_todo_cache.dart';
import 'personal_action_section.dart';

/// Hub entry for the Personal Surveys page.
class PersonalSurveysSection extends StatelessWidget {
  const PersonalSurveysSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    context.select((AppContext c) => c.sessionEpoch);
    context.select((AppContext c) => c.catalogsEpoch);
    final appContext = Provider.of<AppContext>(context, listen: false);
    final manage = SurveyAccess.showsSurveyManageLists(
      actor: appContext.currentUser,
      groups: appContext.allCellGroups,
      isGuest: appContext.isCurrentUserGuest,
      authId: appContext.currentUser.authID,
    );

    return ListenableBuilder(
      listenable: SurveyTodoCache.instance,
      builder: (context, _) {
        final count = SurveyTodoCache.instance.count;
        return PersonalActionSection(
          title: l10n.personalSurveysSectionTitle,
          headingPhotoUrl: LandingPhotoUrls.personalSurveys,
          actions: [
            PersonalAction(
              icon: Icons.edit_note_rounded,
              title: l10n.surveysTitle,
              subtitle: manage
                  ? l10n.surveysPersonalHomeSubtitle
                  : l10n.surveysYourSurveysSubtitle,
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
