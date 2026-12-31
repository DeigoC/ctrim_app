import 'package:flutter/material.dart';

import '../../utility/app_context.dart';
import '../../utility/landing_photo_urls.dart';
import '../media/landing_photo_band.dart';
import '../user_avatar.dart';

class PersonalProfileCard extends StatelessWidget {
  const PersonalProfileCard({
    super.key,
    required this.appContext,
    required this.wide,
  });

  final AppContext appContext;
  final bool wide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (appContext.isCurrentUserGuest) {
      return _buildGreetingPanel(
        colorScheme,
        child: _buildGuestWelcome(theme, colorScheme),
      );
    }
    return _buildGreetingPanel(
      colorScheme,
      child: _buildUserProfile(theme, colorScheme),
    );
  }

  Widget _buildGreetingPanel(
    ColorScheme colorScheme, {
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colorScheme.primary.withValues(alpha: 0.07),
            colorScheme.surfaceContainerLow,
          ],
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LandingPhotoBand(
            imageUrl: LandingPhotoUrls.personalHub,
            height: LandingPhotoBand.personalHubHeight(wide: wide),
            showWarmBottomGradient: true,
            borderRadius: 0,
          ),
          child,
        ],
      ),
    );
  }

  Widget _buildGuestWelcome(ThemeData theme, ColorScheme colorScheme) {
    return Padding(
      padding: wide
          ? const EdgeInsets.symmetric(horizontal: 28, vertical: 28)
          : const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            Icons.person_outline_rounded,
            size: wide ? 48 : 40,
            color: colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome to CTRIM',
            textAlign: TextAlign.center,
            style: (wide
                    ? theme.textTheme.headlineSmall
                    : theme.textTheme.titleLarge)
                ?.copyWith(
              fontFamily: theme.textTheme.displaySmall?.fontFamily,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Create an account to follow post updates, choose your notifications, and set up your profile. Your schedule appears here once you\'re added to a team or a meeting.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserProfile(ThemeData theme, ColorScheme colorScheme) {
    final double avatarRadius = wide ? 40 : 28;
    final EdgeInsets padding = wide
        ? const EdgeInsets.symmetric(horizontal: 28, vertical: 24)
        : const EdgeInsets.all(20);

    return Padding(
      padding: padding,
      child: Row(
        children: [
          Hero(
            tag: 'user_avatar_${appContext.currentUser.id}',
            child: MyUserAvatar(
              appContext.currentUser,
              radius: avatarRadius,
            ),
          ),
          SizedBox(width: wide ? 24 : 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hi, ${appContext.currentUser.forname}!',
                  style: (wide
                          ? theme.textTheme.headlineSmall
                          : theme.textTheme.titleLarge)
                      ?.copyWith(
                    fontFamily: theme.textTheme.displaySmall?.fontFamily,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  appContext.currentUser.location,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (appContext.currentUser.isAreaAdmin) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      'Admin',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
