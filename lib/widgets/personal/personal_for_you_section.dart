import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/landing_photo_urls.dart';
import 'personal_action_section.dart';
import 'personal_settings_section.dart';

/// Everyday Personal shortcuts: sign-in or posts, post tags, Product Guide.
class PersonalForYouSection extends StatelessWidget {
  const PersonalForYouSection({
    super.key,
    required this.appContext,
    required this.layout,
    this.gridColumns = 2,
    this.onSignIn,
  });

  final AppContext appContext;
  final PersonalActionLayout layout;
  final int gridColumns;
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PersonalActionSection(
      title: l10n.personalForYouSectionTitle,
      headingPhotoUrl: LandingPhotoUrls.personalForYou,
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
    final productGuide = PersonalAction(
      icon: Icons.menu_book_rounded,
      title: l10n.personalProductGuideTitle,
      subtitle: appContext.isCurrentUserGuest
          ? l10n.personalProductGuideGuestSubtitle
          : l10n.personalProductGuideSignedInSubtitle,
      onTap: () => launchUrlString(
        PersonalSettingsSection.productGuideUrlFor(
          signedIn: !appContext.isCurrentUserGuest,
        ),
      ),
      iconColor: colorScheme.primary,
    );

    if (appContext.isCurrentUserGuest) {
      return [
        PersonalAction(
          icon: Icons.login_rounded,
          title: l10n.personalSignInTitle,
          subtitle: l10n.personalSignInSubtitle,
          onTap: onSignIn!,
          iconColor: colorScheme.primary,
        ),
        productGuide,
      ];
    }

    return [
      PersonalAction(
        icon: Icons.article_rounded,
        title: l10n.myPostsTitle,
        subtitle: l10n.personalMyPostsSubtitle,
        onTap: () => AppLinks.openPersonalPosts(context),
        iconColor: colorScheme.primary,
      ),
      PersonalAction(
        icon: Icons.style_rounded,
        title: l10n.managePostTagsMenuTitle,
        subtitle: l10n.managePostTagsMenuSubtitle,
        onTap: () => AppLinks.openPersonalPostTags(context),
        iconColor: colorScheme.primary,
      ),
      productGuide,
    ];
  }
}
