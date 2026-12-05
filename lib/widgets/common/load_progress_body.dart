import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/load_error_guidance.dart';

/// Status + determinate progress used while loading posts / templates / setup.
class LoadProgressBody extends StatelessWidget {
  const LoadProgressBody({
    super.key,
    required this.message,
    required this.completedSteps,
    required this.totalSteps,
    this.error,
    this.onRetry,
    this.errorTitle = 'Something went wrong',
    this.padding = const EdgeInsets.all(24),
  });

  final String message;
  final int completedSteps;
  final int totalSteps;
  final Object? error;
  final VoidCallback? onRetry;
  final String errorTitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    if (error != null) {
      return _LoadErrorBody(
        error: error!,
        errorTitle: errorTitle,
        onRetry: onRetry,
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

class _LoadErrorBody extends StatefulWidget {
  const _LoadErrorBody({
    required this.error,
    required this.errorTitle,
    required this.padding,
    this.onRetry,
  });

  final Object error;
  final String errorTitle;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onRetry;

  @override
  State<_LoadErrorBody> createState() => _LoadErrorBodyState();
}

class _LoadErrorBodyState extends State<_LoadErrorBody> {
  bool _detailsExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final suggestBrowser =
        LoadErrorGuidance.suggestsOpenInDedicatedBrowser(widget.error);
    final pageUrl = LoadErrorGuidance.pageUrl(context);
    final details = LoadErrorGuidance.shareableDetails(
      error: widget.error,
      pageUrl: pageUrl,
    );

    return Center(
      child: Padding(
        padding: widget.padding,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.error_outline, size: 48, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(
                widget.errorTitle,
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
                if (widget.onRetry != null) ...[
                  const SizedBox(height: 12),
                  FilledButton.tonal(
                    onPressed: widget.onRetry,
                    child: Text(l10n?.loadProgressRetry ?? 'Retry'),
                  ),
                ],
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    setState(() => _detailsExpanded = !_detailsExpanded);
                  },
                  child: Text(
                    _detailsExpanded
                        ? (l10n?.loadErrorHideDetails ??
                            'Hide technical details')
                        : (l10n?.loadErrorSeeDetails ??
                            'See technical details'),
                  ),
                ),
                if (_detailsExpanded) ...[
                  const SizedBox(height: 4),
                  _TechnicalDetails(
                    details: details,
                    onCopy: () => _copyDetails(context, details, l10n),
                    copyLabel:
                        l10n?.loadErrorCopyDetails ?? 'Copy error details',
                  ),
                ],
              ] else ...[
                Text(
                  '${widget.error}',
                  textAlign: TextAlign.center,
                  style: textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                if (widget.onRetry != null) ...[
                  const SizedBox(height: 24),
                  FilledButton.tonal(
                    onPressed: widget.onRetry,
                    child: Text(l10n?.loadProgressRetry ?? 'Retry'),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openInBrowser(String pageUrl) async {
    await launchUrlString(pageUrl, mode: LaunchMode.externalApplication);
  }

  Future<void> _copyDetails(
    BuildContext context,
    String details,
    AppLocalizations? l10n,
  ) async {
    await Clipboard.setData(ClipboardData(text: details));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n?.loadErrorDetailsCopied ?? 'Error details copied'),
      ),
    );
  }
}

class _TechnicalDetails extends StatelessWidget {
  const _TechnicalDetails({
    required this.details,
    required this.onCopy,
    required this.copyLabel,
  });

  final String details;
  final VoidCallback onCopy;
  final String copyLabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SelectableText(
              details,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontFamily: 'monospace',
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: onCopy,
                icon: const Icon(Icons.copy_rounded, size: 16),
                label: Text(copyLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
