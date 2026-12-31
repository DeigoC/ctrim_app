import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../utility/responsive_layout.dart';
import '../media/landing_photo_band.dart';

class PersonalAction {
  const PersonalAction({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.iconColor,
    this.trailing,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color iconColor;
  final Widget? trailing;
}

/// Personal hub action layouts locked in `docs/ui/visual-language.md` §5.
enum PersonalActionLayout {
  /// Phone (all sections) and wide Admin / Settings.
  groupedList,

  /// Wide For You / People & Teams — flat icon tiles, not elevated cards.
  iconGrid,
}

class PersonalActionSection extends StatelessWidget {
  const PersonalActionSection({
    super.key,
    required this.title,
    required this.actions,
    required this.layout,
    this.gridColumns = 2,
    this.titleIcon,
    this.showTitle = true,
    this.headingPhotoUrl,
  });

  final String title;
  final List<PersonalAction> actions;
  final PersonalActionLayout layout;
  final int gridColumns;
  final IconData? titleIcon;
  final bool showTitle;

  /// Square heading photo on the left of the rows or tiles. Title stays above.
  final String? headingPhotoUrl;

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final actionBody = layout == PersonalActionLayout.iconGrid
        ? _buildActionGrid(actions, theme, colorScheme, columns: gridColumns)
        : _buildActionList(actions, colorScheme);
    final photoUrl = headingPhotoUrl;
    final showPhoto = showTitle && photoUrl != null && photoUrl.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle) ...[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Row(
              children: [
                if (titleIcon != null) ...[
                  Icon(titleIcon, size: 20, color: colorScheme.primary),
                  const SizedBox(width: 8),
                ],
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (showPhoto)
          _buildHeadingPair(
            context,
            imageUrl: photoUrl,
            actions: actionBody,
          )
        else
          actionBody,
      ],
    );
  }

  Widget _buildHeadingPair(
    BuildContext context, {
    required String imageUrl,
    required Widget actions,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = ResponsiveLayout.isWideScreenOf(context);
        final side = LandingPhotoBand.headingSquareSide(
          wide: wide,
          sectionWidth: constraints.maxWidth,
        );
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LandingPhotoBand.square(
              imageUrl: imageUrl,
              side: side,
            ),
            SizedBox(width: LandingPhotoBand.headingSquareGap(wide: wide)),
            Expanded(child: actions),
          ],
        );
      },
    );
  }

  Widget _buildActionList(
    List<PersonalAction> actions,
    ColorScheme colorScheme,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Column(
        children: [
          for (var i = 0; i < actions.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 72),
            PersonalActionListTile(
              icon: actions[i].icon,
              title: actions[i].title,
              subtitle: actions[i].subtitle,
              onTap: actions[i].onTap,
              iconColor: actions[i].iconColor,
              trailing: actions[i].trailing,
              isFirst: i == 0,
              isLast: i == actions.length - 1,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionGrid(
    List<PersonalAction> actions,
    ThemeData theme,
    ColorScheme colorScheme, {
    required int columns,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final spacing = 12.0;
        final itemWidth = columns <= 1
            ? constraints.maxWidth
            : (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final action in actions)
              SizedBox(
                width: itemWidth,
                child: _buildActionGridTile(action, theme, colorScheme),
              ),
          ],
        );
      },
    );
  }

  Widget _buildActionGridTile(
    PersonalAction action,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    return Material(
      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          action.onTap();
        },
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: action.iconColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      action.icon,
                      color: action.iconColor,
                      size: 22,
                    ),
                  ),
                  const Spacer(),
                  if (action.trailing != null)
                    action.trailing!
                  else
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: colorScheme.onSurfaceVariant,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                action.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                action.subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PersonalActionListTile extends StatelessWidget {
  const PersonalActionListTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    required this.iconColor,
    this.trailing,
    this.isFirst = false,
    this.isLast = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final Color iconColor;
  final Widget? trailing;
  final bool isFirst;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          HapticFeedback.lightImpact();
          onTap();
        },
        borderRadius: BorderRadius.vertical(
          top: isFirst ? const Radius.circular(16) : Radius.zero,
          bottom: isLast ? const Radius.circular(16) : Radius.zero,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: iconColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...[
                const SizedBox(width: 8),
                trailing!,
              ] else ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16,
                  color: colorScheme.onSurfaceVariant,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
