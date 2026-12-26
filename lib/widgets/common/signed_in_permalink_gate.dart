import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../pages/personal/guest_registration_page.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import 'permalink_app_bar_leading.dart';

/// Builds [builder] for signed-in members; guests see a sign-in prompt.
///
/// Use on Personal permalinks that are member-only (My Schedule, My Posts,
/// People, notifications, post tags, Ministry Schedule, surveys, devotionals).
class SignedInPermalinkGate extends StatelessWidget {
  const SignedInPermalinkGate({
    super.key,
    required this.pageTitle,
    required this.builder,
  });

  final String pageTitle;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => c.sessionEpoch);
    final isGuest =
        Provider.of<AppContext>(context, listen: false).isCurrentUserGuest;
    if (!isGuest) return builder(context);

    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        leading: PermalinkAppBarLeading.homeOrNull(context),
        title: Text(pageTitle),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 48,
                  color: colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 16),
                Text(
                  l10n.signedInPermalinkRequiredTitle,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.signedInPermalinkRequiredBody,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const GuestRegistrationPage(),
                      ),
                    );
                  },
                  child: Text(l10n.signedInPermalinkSignIn),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
