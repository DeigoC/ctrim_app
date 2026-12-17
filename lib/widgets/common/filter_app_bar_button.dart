import 'package:flutter/material.dart';

/// Tonal or plain app-bar control that opens a tune / sort sheet.
class FilterAppBarButton extends StatelessWidget {
  const FilterAppBarButton({
    super.key,
    required this.onPressed,
    required this.tooltip,
    this.icon = Icons.tune,
    this.active = false,
    this.badgeCount,
    this.tonal = true,
  });

  final VoidCallback onPressed;
  final String tooltip;
  final IconData icon;

  /// Shows a badge when true (or when [badgeCount] is greater than zero).
  final bool active;

  /// When non-null and greater than zero, the badge shows this count.
  final int? badgeCount;

  /// Soft primary-container fill used on bulletin / Ministry Schedule bars.
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final count = badgeCount;
    final showBadge = count != null ? count > 0 : active;

    return IconButton(
      onPressed: onPressed,
      tooltip: tooltip,
      style: tonal
          ? IconButton.styleFrom(
              backgroundColor:
                  colorScheme.primaryContainer.withValues(alpha: 0.3),
              foregroundColor: colorScheme.primary,
            )
          : null,
      icon: Badge(
        isLabelVisible: showBadge,
        label: count != null && count > 0 ? Text('$count') : null,
        child: Icon(icon),
      ),
    );
  }
}
