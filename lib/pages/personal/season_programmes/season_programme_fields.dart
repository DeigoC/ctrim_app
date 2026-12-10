import 'package:flutter/material.dart';

import '../../../models/post_tag.dart';
import '../../../models/post_template.dart';
import '../../../models/season_programme.dart';
import '../../../utility/bulk_post_dates.dart';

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
