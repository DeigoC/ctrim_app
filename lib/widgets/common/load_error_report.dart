import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../src/localization/app_localizations.dart';
import '../../utility/load_error_guidance.dart';

/// Copyable technical details for a page or section load failure.
class LoadErrorReport extends StatefulWidget {
  const LoadErrorReport({
    super.key,
    required this.error,
    this.stackTrace,
    this.showErrorText = false,
    this.compact = false,
    this.initiallyExpanded = false,
  });

  final Object error;
  final StackTrace? stackTrace;

  /// When true, the raw error is shown as selectable text above the controls.
  final bool showErrorText;

  /// Smaller type for inline hub / card errors.
  final bool compact;

  /// Start with the page URL / stack block open.
  final bool initiallyExpanded;

  @override
  State<LoadErrorReport> createState() => _LoadErrorReportState();
}

class _LoadErrorReportState extends State<LoadErrorReport> {
  late bool _detailsExpanded = widget.initiallyExpanded;

  String _details(BuildContext context) {
    return LoadErrorGuidance.shareableDetails(
      error: widget.error,
      pageUrl: LoadErrorGuidance.pageUrl(context),
      stackTrace: widget.stackTrace,
    );
  }

  Future<void> _copy(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: _details(context)));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(l10n?.loadErrorDetailsCopied ?? 'Error details copied'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final details = _details(context);
    final errorText = LoadFailure.unwrap(widget.error).toString();
    final bodyStyle = (widget.compact
            ? theme.textTheme.bodySmall
            : theme.textTheme.bodyMedium)
        ?.copyWith(color: colorScheme.onSurfaceVariant);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showErrorText) ...[
          SelectableText(
            errorText,
            textAlign: widget.compact ? TextAlign.start : TextAlign.center,
            style: bodyStyle,
          ),
          const SizedBox(height: 8),
        ],
        Wrap(
          alignment:
              widget.compact ? WrapAlignment.start : WrapAlignment.center,
          spacing: 4,
          children: [
            TextButton(
              onPressed: () {
                setState(() => _detailsExpanded = !_detailsExpanded);
              },
              child: Text(
                _detailsExpanded
                    ? (l10n?.loadErrorHideDetails ?? 'Hide technical details')
                    : (l10n?.loadErrorSeeDetails ?? 'See technical details'),
              ),
            ),
            TextButton.icon(
              onPressed: () => _copy(context),
              icon: const Icon(Icons.copy_rounded, size: 16),
              label: Text(l10n?.loadErrorCopyDetails ?? 'Copy error details'),
            ),
          ],
        ),
        if (_detailsExpanded) ...[
          const SizedBox(height: 4),
          _TechnicalDetails(details: details),
        ],
      ],
    );
  }
}

class _TechnicalDetails extends StatelessWidget {
  const _TechnicalDetails({required this.details});

  final String details;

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
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
        child: SelectableText(
          details,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
            fontFamily: 'monospace',
          ),
        ),
      ),
    );
  }
}
