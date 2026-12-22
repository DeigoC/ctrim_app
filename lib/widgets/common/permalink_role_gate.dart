import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import 'permalink_app_bar_leading.dart';
import 'signed_in_permalink_gate.dart';

/// Permalink gate for Leader / role-restricted create and edit URLs.
///
/// Guests see the same sign-in prompt as member Personal links. After
/// sign-in, [allow] is checked again. Signed-in people who fail [allow] see
/// a denied page with Home / up. The form is built only when [allow] is
/// true. Listens to [AppContext.sessionEpoch].
class PermalinkRoleGate extends StatelessWidget {
  const PermalinkRoleGate({
    super.key,
    required this.pageTitle,
    required this.allow,
    required this.deniedMessage,
    required this.builder,
  });

  final String pageTitle;
  final bool Function(User user) allow;
  final String deniedMessage;
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => c.sessionEpoch);
    final appContext = Provider.of<AppContext>(context, listen: false);
    if (appContext.isCurrentUserGuest) {
      return SignedInPermalinkGate(
        pageTitle: pageTitle,
        builder: _allowedOrDenied,
      );
    }
    return _allowedOrDenied(context);
  }

  Widget _allowedOrDenied(BuildContext context) {
    final user = Provider.of<AppContext>(context, listen: false).currentUser;
    if (allow(user)) return builder(context);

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
                  l10n.permalinkRoleDeniedTitle,
                  textAlign: TextAlign.center,
                  style: textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                Text(
                  deniedMessage,
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => PermalinkAppBarLeading.leave(context),
                  child: Text(
                    PermalinkAppBarLeading.isRootPermalink(context)
                        ? l10n.permalinkGoHome
                        : MaterialLocalizations.of(context).backButtonTooltip,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
