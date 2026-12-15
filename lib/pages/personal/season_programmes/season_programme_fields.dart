import 'package:flutter/material.dart';

import '../../../models/event/event_head.dart';
import '../../../models/post_tag.dart';
import '../../../models/post_template.dart';
import '../../../models/season_programme.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/bulk_post_dates.dart';
import '../../../utility/season_programme_wiring.dart';

InputDecoration seasonFieldDecoration(
  String label, {
  String? helper,
  IconData? icon,
}) {
  return InputDecoration(
    labelText: label,
    helperText: helper,
    helperMaxLines: 4,
    prefixIcon: icon == null ? null : Icon(icon),
    filled: true,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
  );
}

const List<String> seasonWeekdayLabels = [
  'Mon',
  'Tue',
  'Wed',
  'Thu',
  'Fri',
  'Sat',
  'Sun',
];

String seasonLineSummary({
  required SeasonProgrammeLine line,
  required List<PostTag> tags,
  required List<PostTemplate> templates,
  required String weeksLabel,
}) {
  final days = everyDaysOfWeekLabel(line.daysOfWeek);
  final template = seasonTemplateTitle(templates, line.dayTemplateId);
  final parts = <String>[
    if (days.isNotEmpty) days,
    if (template.isNotEmpty) template,
    weeksLabel,
  ];
  return parts.join(' · ');
}

String seasonHeadLabel(EventHead head) {
  final title = head.title.trim();
  return title.isEmpty ? head.id : title;
}

String? seasonAttachMessage(
  AppLocalizations l10n,
  SeasonAttachRefusal? refusal, {
  required bool eventType,
}) {
  if (refusal == null) return null;
  return switch (refusal) {
    SeasonAttachRefusal.missing => l10n.seasonProgrammesAttachRefusedMissing,
    SeasonAttachRefusal.dated ||
    SeasonAttachRefusal.notPeriodParent =>
      l10n.seasonProgrammesAttachRefusedKind,
    SeasonAttachRefusal.wrongParent => eventType
        ? l10n.seasonProgrammesAttachRefusedEventParent
        : l10n.seasonProgrammesAttachRefusedParent,
  };
}

String seasonTagName(List<PostTag> tags, String id) {
  for (final tag in tags) {
    if (tag.id == id && tag.name.trim().isNotEmpty) return tag.name.trim();
  }
  return 'Service';
}

String seasonTemplateTitle(List<PostTemplate> templates, String id) {
  for (final template in templates) {
    if (template.id == id) return template.title.trim();
  }
  return '';
}

/// Compact empty panel for missing root / year / attach choices.
class SeasonProgrammeEmpty extends StatelessWidget {
  const SeasonProgrammeEmpty({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String body;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 36, color: colorScheme.primary),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: 16),
            FilledButton.tonal(
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Service templates for [location], or every service template when none match.
List<PostTemplate> seasonServiceTemplates(
  List<PostTemplate> templates,
  String location,
) {
  final services = templates
      .where((template) => template.category == PostTemplateCategory.service)
      .toList();
  final place = location.trim().toLowerCase();
  final matched = services
      .where((template) => template.location.trim().toLowerCase() == place)
      .toList();
  matched.sort((a, b) => a.title.compareTo(b.title));
  if (matched.isNotEmpty) return matched;
  services.sort((a, b) => a.title.compareTo(b.title));
  return services;
}

List<PostTag> seasonActiveTags(List<PostTag> tags) {
  final active = tags.where((tag) => tag.isActive).toList();
  active.sort((a, b) => a.name.compareTo(b.name));
  return active;
}

class SeasonServiceCard extends StatelessWidget {
  const SeasonServiceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.enabled,
    this.onEnabled,
    this.onEdit,
    this.editTooltip,
    this.onRemove,
    this.removeLabel,
  });

  final String title;
  final String subtitle;
  final bool enabled;
  final ValueChanged<bool>? onEnabled;
  final VoidCallback? onEdit;
  final String? editTooltip;
  final VoidCallback? onRemove;
  final String? removeLabel;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: textTheme.titleSmall),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (onRemove != null)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: onRemove,
                        child: Text(removeLabel ?? ''),
                      ),
                    ),
                ],
              ),
            ),
            if (onEdit != null)
              IconButton(
                tooltip: editTooltip,
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined),
              ),
            if (onEnabled != null) Switch(value: enabled, onChanged: onEnabled),
          ],
        ),
      ),
    );
  }
}

class SeasonDateButton extends StatelessWidget {
  const SeasonDateButton({
    super.key,
    required this.label,
    required this.value,
    required this.onPressed,
  });

  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: onPressed,
      child: Align(
        alignment: Alignment.centerLeft,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelLarge),
              Text(value),
            ],
          ),
        ),
      ),
    );
  }
}

/// Create a post, or attach one that already exists.
class SeasonCreateOrAttach extends StatelessWidget {
  const SeasonCreateOrAttach({
    super.key,
    required this.attach,
    required this.createLabel,
    required this.attachLabel,
    required this.onChanged,
    this.keepLabel,
    this.keep = false,
  });

  final bool attach;
  final bool keep;
  final String createLabel;
  final String attachLabel;
  final String? keepLabel;
  final ValueChanged<SeasonPostChoice> onChanged;

  @override
  Widget build(BuildContext context) {
    final choice = keep
        ? SeasonPostChoice.keep
        : attach
            ? SeasonPostChoice.attach
            : SeasonPostChoice.create;
    final colorScheme = Theme.of(context).colorScheme;
    ChoiceChip chip(SeasonPostChoice value, String label) {
      return ChoiceChip(
        label: Text(label),
        selected: choice == value,
        showCheckmark: false,
        selectedColor: colorScheme.primaryContainer,
        onSelected: (_) => onChanged(value),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        if (keepLabel != null) chip(SeasonPostChoice.keep, keepLabel!),
        chip(SeasonPostChoice.create, createLabel),
        chip(SeasonPostChoice.attach, attachLabel),
      ],
    );
  }
}

enum SeasonPostChoice { keep, create, attach }

class SeasonHeadDropdown extends StatelessWidget {
  const SeasonHeadDropdown({
    super.key,
    required this.label,
    required this.heads,
    required this.value,
    required this.onChanged,
    this.helper,
    this.icon = Icons.account_tree_outlined,
  });

  final String label;
  final String? helper;
  final IconData icon;
  final List<EventHead> heads;
  final String? value;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final selected = heads.any((head) => head.id == value) ? value : null;
    return DropdownButtonFormField<String>(
      key: ValueKey('$label-$selected'),
      initialValue: selected,
      decoration: seasonFieldDecoration(label, helper: helper, icon: icon),
      items: [
        for (final head in heads)
          DropdownMenuItem(
            value: head.id,
            child: Text(seasonHeadLabel(head)),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

class SeasonWeekdayField extends StatelessWidget {
  const SeasonWeekdayField({
    super.key,
    required this.label,
    required this.days,
    required this.onChanged,
  });

  final String label;
  final List<int> days;
  final ValueChanged<List<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var index = 0; index < seasonWeekdayLabels.length; index++)
              FilterChip(
                label: Text(seasonWeekdayLabels[index]),
                selected: days.contains(index + 1),
                showCheckmark: false,
                selectedColor: colorScheme.primaryContainer,
                onSelected: (selected) {
                  final next = List<int>.from(days);
                  final day = index + 1;
                  if (selected) {
                    next.add(day);
                  } else {
                    next.remove(day);
                  }
                  next.sort();
                  onChanged(next);
                },
              ),
          ],
        ),
      ],
    );
  }
}
