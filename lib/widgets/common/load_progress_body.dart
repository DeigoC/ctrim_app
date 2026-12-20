import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/load_error_guidance.dart';
import 'load_error_report.dart';

/// Status + determinate progress used while loading posts / templates / setup.
class LoadProgressBody extends StatelessWidget {
  const LoadProgressBody({
    super.key,
    required this.message,
    required this.completedSteps,
    required this.totalSteps,
    this.error,
    this.errorStackTrace,
    this.onRetry,
    this.errorTitle = 'Something went wrong',
    this.errorActionLabel,
    this.onErrorAction,
    this.padding = const EdgeInsets.all(24),
  });

  final String message;
  final int completedSteps;
  final int totalSteps;
  final Object? error;
  final StackTrace? errorStackTrace;
  final VoidCallback? onRetry;
  final String errorTitle;
  final String? errorActionLabel;
  final VoidCallback? onErrorAction;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return _LoadErrorBody(
        error: error!,
        errorStackTrace: errorStackTrace,
        errorTitle: errorTitle,
        onRetry: onRetry,
        errorActionLabel: errorActionLabel,
        onErrorAction: onErrorAction,
        padding: padding,
      );
    }

    final double? progress =
        totalSteps > 0 ? (completedSteps / totalSteps).clamp(0.0, 1.0) : null;

    return Center(
      child: Padding(
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (totalSteps > 1) ...[
                const SizedBox(height: 8),
                Text(
                  '$completedSteps of $totalSteps',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LoadErrorBody extends StatelessWidget {
  const _LoadErrorBody({
    required this.error,
    required this.errorTitle,
    required this.padding,
    this.errorStackTrace,
    this.onRetry,
    this.errorActionLabel,
    this.onErrorAction,
  });

  final Object error;
  final StackTrace? errorStackTrace;
  final String errorTitle;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onRetry;
  final String? errorActionLabel;
  final VoidCallback? onErrorAction;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final suggestBrowser =
        LoadErrorGuidance.suggestsOpenInDedicatedBrowser(error);
    final pageUrl = LoadErrorGuidance.pageUrl(context);

    return Center(
      child: SingleChildScrollView(
        padding: padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.error_outline, size: 48, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(
                errorTitle,
                textAlign: TextAlign.center,
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 8),
              if (suggestBrowser) ...[
                Text(
                  l10n?.loadErrorOpenInBrowserBody ??
                      'This page could not load in a browser built into '
                          'another app (for example Messenger). Open it in '
                          'Chrome, Safari, or another dedicated browser.',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: () => _openInBrowser(pageUrl),
                  icon: const Icon(Icons.open_in_browser_rounded, size: 18),
                  label: Text(
                    l10n?.loadErrorOpenInBrowserButton ?? 'Open in browser',
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: onRetry,
                    child: Text(l10n?.loadProgressRetry ?? 'Retry'),
                  ),
                ],
              ] else ...[
                SelectableText(
                  LoadFailure.unwrap(error).toString(),
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (onRetry != null) ...[
                  const SizedBox(height: 24),
                  FilledButton.tonal(
                    onPressed: onRetry,
                    child: Text(l10n?.loadProgressRetry ?? 'Retry'),
                  ),
                ],
              ],
              if (onErrorAction != null && errorActionLabel != null) ...[
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: onErrorAction,
                  child: Text(errorActionLabel!),
                ),
              ],
              const SizedBox(height: 8),
              LoadErrorReport(
                error: error,
                stackTrace: errorStackTrace,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openInBrowser(String pageUrl) async {
    await launchUrlString(pageUrl, mode: LaunchMode.externalApplication);
  }
}
