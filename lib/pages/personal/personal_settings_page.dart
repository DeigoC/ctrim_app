import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/notifications/notification_permission_prompt.dart';
import '../../utility/notifications/notification_subscription_service.dart';
import '../../utility/pwa_install_service.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/personal/personal_settings_section.dart';
import '../../widgets/responsive_content.dart';
import 'edit_profile_picture_page.dart';

/// Appearance, account prefs, notifications, share, and legal links.
///
/// Guests can open this page. Signed-in rows stay hidden until they sign in.
class PersonalSettingsPage extends StatefulWidget {
  const PersonalSettingsPage({super.key});

  @override
  State<PersonalSettingsPage> createState() => _PersonalSettingsPageState();
}

class _PersonalSettingsPageState extends State<PersonalSettingsPage> {
  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => c.sessionEpoch);
    final appContext = context.read<AppContext>();
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        leading: PermalinkAppBarLeading.homeOrNull(context),
        title: Text(l10n.personalSettingsPageTitle),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
      ),
      body: ResponsiveContent(
        narrowPadding: 16,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 8, 0, 32),
          children: [
            PersonalSettingsSection(
              appContext: appContext,
              onPushNotifications: appContext.isCurrentUserGuest
                  ? null
                  : () => AppLinks.openPersonalNotifications(context),
              onEnableNotifications: appContext.isCurrentUserGuest
                  ? null
                  : () => _onEnableNotificationsClick(appContext),
              onProfilePicture: appContext.isCurrentUserGuest
                  ? null
                  : _onProfilePictureClick,
              onShareWebApp: () => AppLinks.openPersonalShare(context),
              showTitle: false,
            ),
          ],
        ),
      ),
    );
  }

  void _onProfilePictureClick() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EditProfilePicturePage()),
    );
  }

  Future<void> _onEnableNotificationsClick(AppContext appContext) async {
    final authId = AuthManager().currentAuthUID;
    final pwa = PwaInstallService.instance;

    final result = await NotificationPermissionPrompt.promptAndRegister(
      context: context,
      prefs: appContext.sharedPref,
      authId: authId,
      isGuest: appContext.isCurrentUserGuest,
    );

    appContext.analytics.logNotifPermission(granted: result.isEnabled);

    if (result.isEnabled) {
      appContext.sharedPref.setSubscribedToBelfast(true);

      final webAuthId =
          kIsWeb && !appContext.isCurrentUserGuest ? authId : null;
      final reconcile = await NotificationSubscriptionService().reconcile(
        prefs: appContext.sharedPref,
        webAuthId: webAuthId,
      );

      if (!mounted) return;
      final ok = reconcile.failed == 0;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok
                ? '✓ Notifications enabled (${reconcile.succeeded} topics).'
                : 'Token saved, but ${reconcile.failed} topic(s) failed. '
                    'Open Push Notifications → This device to repair.',
          ),
          backgroundColor: ok ? Colors.green : Colors.orange.shade800,
          duration: const Duration(seconds: 3),
        ),
      );
      setState(() {});
      return;
    }

    if (!mounted) return;
    if (result.outcome == NotificationPromptOutcome.declined ||
        result.outcome == NotificationPromptOutcome.blockedByPwa) {
      return;
    }

    final hint = kIsWeb && pwa.isIosBrowser && !pwa.isInstalled
        ? 'On iPhone/iPad, open CTRIM from the Home Screen app and try again.'
        : 'Could not enable notifications. Check permission and try again.';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(hint), duration: const Duration(seconds: 4)),
    );
  }
}
