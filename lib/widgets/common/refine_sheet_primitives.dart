import 'package:flutter/material.dart';

import '../../models/user_tag.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/catalog/volunteer_locations.dart';
import '../catalog/user_tag_chip.dart';

/// Section title used inside tune / refine [ActionSheetShell] bodies.
class RefineSheetSectionLabel extends StatelessWidget {
  const RefineSheetSectionLabel(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Text(
        label,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

/// Padded [Wrap] for filter chips inside a refine sheet.
class RefineSheetChipWrap extends StatelessWidget {
  const RefineSheetChipWrap({
    super.key,
    required this.children,
    this.padding = const EdgeInsets.fromLTRB(20, 0, 20, 8),
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: children,
      ),
    );
  }
}

/// Collapsed block for secondary refine controls (roles, ministry wall, etc.).
class RefineMoreFilters extends StatelessWidget {
  const RefineMoreFilters({
    super.key,
    required this.children,
    this.title,
    this.subtitle,
    this.initiallyExpanded = false,
  });

  final List<Widget> children;
  final String? title;
  final String? subtitle;
  final bool initiallyExpanded;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Material(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          title: Text(
            title ?? l10n.refineMoreFilters,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
          children: children,
        ),
      ),
    );
  }
}

/// Location filter chips for refine sheets (directory, picker, Ministry Schedule).
class RefineLocationChips extends StatelessWidget {
  const RefineLocationChips({
    super.key,
    required this.locations,
    required this.selected,
    required this.onSelected,
    this.allLabel,
  });

  final List<String> locations;
  final String selected;
  final ValueChanged<String> onSelected;
  final String? allLabel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final resolvedAll = allLabel ?? l10n.volunteersFilterAll;

    return RefineSheetChipWrap(
      children: [
        for (final location in locations)
          FilterChip(
            label: Text(
              location == VolunteerLocations.all ? resolvedAll : location,
            ),
            selected: selected == location,
            onSelected: (value) {
              if (!value) return;
              onSelected(location);
            },
          ),
      ],
    );
  }
}

/// Full ministry chip wall for refine sheets.
class RefineMinistryChips extends StatelessWidget {
  const RefineMinistryChips({
    super.key,
    required this.tags,
    required this.selectedIds,
    required this.onToggle,
    this.onClear,
    this.clearLabel,
  });

  final List<UserTag> tags;
  final Set<String> selectedIds;
  final ValueChanged<UserTag> onToggle;
  final VoidCallback? onClear;
  final String? clearLabel;

  @override
  Widget build(BuildContext context) {
    if (tags.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (onClear != null && selectedIds.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 20, 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.filter_alt_off, size: 18),
                label: Text(clearLabel ?? AppLocalizations.of(context)!.volunteersClearFilters),
              ),
            ),
          ),
        RefineSheetChipWrap(
          children: [
            for (final tag in tags)
              UserTagChip(
                tag: tag,
                selected: selectedIds.contains(tag.id),
                onTap: () => onToggle(tag),
              ),
          ],
        ),
      ],
    );
  }
}

/// One-line summary of selected ministries on first paint of a refine sheet.
class RefineMinistrySummary extends StatelessWidget {
  const RefineMinistrySummary({
    super.key,
    required this.tags,
    required this.selectedIds,
  });

  final List<UserTag> tags;
  final Set<String> selectedIds;

  @override
  Widget build(BuildContext context) {
    if (selectedIds.isEmpty) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final selected = tags.where((t) => selectedIds.contains(t.id)).toList();
    final text = selected.isEmpty
        ? l10n.volunteersFilterTagsCount(selectedIds.length)
        : selected.map((t) => t.name).join(', ');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Text(
        text,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
