import 'package:flutter/material.dart';

import '../../pages/personal/devotional_manage_page.dart';
import '../../pages/personal/devotional_review_page.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_links.dart';
import '../../utility/landing_photo_urls.dart';
import 'personal_action_section.dart';

/// Hub entry for the Personal devotionals journal.
class PersonalDevotionalsSection extends StatelessWidget {
  const PersonalDevotionalsSection({
    super.key,
    this.showReview = false,
    this.showManage = false,
  });

  final bool showReview;
  final bool showManage;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return PersonalActionSection(
      title: l10n.personalDevotionalsSectionTitle,
      headingPhotoUrl: LandingPhotoUrls.personalDevotionals,
      actions: [
        PersonalAction(
          icon: Icons.menu_book_outlined,
          title: l10n.devotionalsTitle,
          subtitle: l10n.devotionalsHomeSubtitle,
          onTap: () => AppLinks.openPersonalDevotionals(context),
          iconColor: colorScheme.primary,
        ),
        if (showReview)
          PersonalAction(
            icon: Icons.calendar_view_week_outlined,
            title: l10n.devotionalsReviewTitle,
            subtitle: l10n.devotionalsReviewSubtitle,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DevotionalReviewPage(),
                ),
              );
            },
            iconColor: colorScheme.primary,
          ),
        if (showManage)
          PersonalAction(
            icon: Icons.tune_rounded,
            title: l10n.devotionalsManageTitle,
            subtitle: l10n.devotionalsManageSubtitle,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const DevotionalManagePage(),
                ),
              );
            },
            iconColor: colorScheme.primary,
          ),
      ],
      layout: PersonalActionLayout.groupedList,
    );
  }
}
