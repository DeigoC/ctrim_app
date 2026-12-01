import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PersonalLogoutSection extends StatelessWidget {
  const PersonalLogoutSection({super.key, required this.onLogout});

  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        onPressed: () {
          HapticFeedback.lightImpact();
          onLogout();
        },
        icon: Icon(Icons.logout_rounded, color: colorScheme.error),
        label: Text(
          'Sign Out',
          style: theme.textTheme.titleSmall?.copyWith(
            color: colorScheme.error,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: TextButton.styleFrom(
          foregroundColor: colorScheme.error,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
      ),
    );
  }
}
