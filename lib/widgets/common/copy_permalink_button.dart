import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/copy_permalink.dart';

/// Copies a create-post or edit-post permalink.
class CopyPermalinkButton extends StatelessWidget {
  const CopyPermalinkButton({
    super.key,
    required this.url,
    this.iconOnly = false,
  });

  final String url;
  final bool iconOnly;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    if (iconOnly) {
      return IconButton(
        tooltip: l10n.permalinkCopyLink,
        icon: const Icon(Icons.link),
        onPressed: () => copyPermalinkToClipboard(context, url),
      );
    }
    return TextButton.icon(
      onPressed: () => copyPermalinkToClipboard(context, url),
      icon: const Icon(Icons.link, size: 18),
      label: Text(l10n.permalinkCopyLink),
    );
  }
}
