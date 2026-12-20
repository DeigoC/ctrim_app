import 'package:flutter/material.dart';

import '../../src/localization/app_localizations.dart';
import 'load_error_report.dart';

/// Inline load failure: friendly message, optional Retry, and a compact
/// [LoadErrorReport]. Full-page fetches stay on [LoadProgressBody].
class LoadErrorInline extends StatelessWidget {
  const LoadErrorInline({
    super.key,
    required this.message,
    required this.error,
    this.stackTrace,
    this.onRetry,
    this.retryLabel,
    this.centered = false,
  });

  final String message;
  final Object error;
  final StackTrace? stackTrace;
  final VoidCallback? onRetry;
  final String? retryLabel;

  /// Center the message and retry, for a section that already paints that way.
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textAlign = centered ? TextAlign.center : TextAlign.start;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          message,
          textAlign: textAlign,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: colorScheme.error,
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: 8),
          Align(
            alignment: centered ? Alignment.center : Alignment.centerLeft,
            child: FilledButton.tonal(
              onPressed: onRetry,
              child: Text(
                retryLabel ?? (l10n?.loadProgressRetry ?? 'Retry'),
              ),
            ),
          ),
        ],
        LoadErrorReport(
          error: error,
          stackTrace: stackTrace,
          compact: true,
        ),
      ],
    );
  }
}
