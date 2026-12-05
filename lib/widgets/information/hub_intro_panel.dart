import 'package:flutter/material.dart';

/// Soft navy-wash intro block for hub tabs (About, Cell Groups, Donations).
///
/// Card-light: border-first panel with a very soft primary wash — not a
/// Material `primaryContainer` gradient card.
class HubIntroPanel extends StatelessWidget {
  const HubIntroPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return DecoratedBox(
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
      child: Padding(
        padding: padding,
        child: child,
      ),
    );
  }
}
