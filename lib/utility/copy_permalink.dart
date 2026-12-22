import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../src/localization/app_localizations.dart';

/// Copies a permalink and confirms with a snack bar.
Future<void> copyPermalinkToClipboard(
  BuildContext context,
  String url,
) async {
  await Clipboard.setData(ClipboardData(text: url));
  if (!context.mounted) return;
  final l10n = AppLocalizations.of(context)!;
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(l10n.permalinkLinkCopied),
      behavior: SnackBarBehavior.floating,
      duration: const Duration(seconds: 2),
    ),
  );
}
