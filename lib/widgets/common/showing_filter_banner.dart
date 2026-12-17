import 'package:flutter/material.dart';

/// Shared “Showing: …” strip for list pages with a tune / sort sheet.
class ShowingFilterBanner extends StatelessWidget {
  const ShowingFilterBanner({
    super.key,
    required this.parts,
    required this.showingLabel,
    required this.onTap,
    this.onClear,
    this.showClearTrailing = true,
    this.icon = Icons.tune,
    this.accent,
    this.tooltip,
    this.maxLines = 2,
  });

  /// Filter summary fragments joined with ` · `.
  final List<String> parts;

  /// Builds the visible line, e.g. `l10n.volunteersShowing` / `bulletinShowing`.
  final String Function(String joinedParts) showingLabel;

  /// Primary tap — open the refine sheet, or clear filters when there is no
  /// separate [onClear].
  final VoidCallback onTap;

  /// When set, a trailing close control calls this instead of [onTap].
  final VoidCallback? onClear;

  /// When true and [onClear] is null, a close icon sits in the tap row.
  /// Ministry Schedule uses false (tap opens the sheet; no clear).
  final bool showClearTrailing;

  final IconData icon;
  final Color? accent;
  final String? tooltip;
  final int maxLines;

  @override
  Widget build(BuildContext context) {
    if (parts.isEmpty) return const SizedBox.shrink();

    final colorScheme = Theme.of(context).colorScheme;
    final resolvedAccent = accent ?? colorScheme.primary;
    final joined = parts.join(' · ');
    final label = showingLabel(joined);

    final row = Row(
      key: ValueKey<String>(joined),
      children: [
        Icon(icon, size: 16, color: resolvedAccent),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: resolvedAccent,
            ),
          ),
        ),
        if (onClear == null && showClearTrailing)
          Icon(Icons.close, size: 16, color: resolvedAccent),
      ],
    );

    final ink = Material(
      color: resolvedAccent.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: resolvedAccent.withValues(alpha: 0.3)),
        ),
        child: Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(20),
                onTap: onTap,
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    16,
                    8,
                    onClear != null ? 8 : 16,
                    8,
                  ),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: row,
                  ),
                ),
              ),
            ),
            if (onClear != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: tooltip,
                onPressed: onClear,
                icon: Icon(Icons.close, size: 16, color: resolvedAccent),
              ),
          ],
        ),
      ),
    );

    if (tooltip == null || onClear != null) return ink;
    return Tooltip(message: tooltip!, child: ink);
  }
}
