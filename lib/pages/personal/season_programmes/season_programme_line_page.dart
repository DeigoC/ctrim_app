import 'package:flutter/material.dart';

import '../../../models/post_tag.dart';
import '../../../models/post_template.dart';
import '../../../models/season_programme.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/dialog_manager.dart';
import '../../../widgets/responsive_content.dart';
import 'season_programme_fields.dart';

/// One service line. Pops a [SeasonProgrammeLine], or nothing when cancelled.
class SeasonProgrammeLinePage extends StatefulWidget {
  const SeasonProgrammeLinePage({
    super.key,
    required this.locationName,
    required this.tags,
    required this.templates,
    required this.takenTagIds,
    required this.enabledLabel,
    this.existing,
    this.lockTag = false,
  });

  final String locationName;
  final List<PostTag> tags;
  final List<PostTemplate> templates;
  final Set<String> takenTagIds;
  final String enabledLabel;
  final SeasonProgrammeLine? existing;
  final bool lockTag;

  @override
  State<SeasonProgrammeLinePage> createState() =>
      _SeasonProgrammeLinePageState();
}

class _SeasonProgrammeLinePageState extends State<SeasonProgrammeLinePage> {
  String? _tagId;
  String? _templateId;
  List<int> _days = const [];
  int _horizon = SeasonProgrammeLine.defaultHorizonWeeks;
  bool _enabled = true;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _tagId = existing?.postTagId;
    _templateId = existing?.dayTemplateId;
    _days = List<int>.from(existing?.daysOfWeek ?? const []);
    _horizon =
        existing?.horizonWeeks ?? SeasonProgrammeLine.defaultHorizonWeeks;
    _enabled = existing?.enabled ?? true;
  }

  void _save() {
    final l10n = AppLocalizations.of(context)!;
    final tagId = _tagId?.trim() ?? '';
    final templateId = _templateId?.trim() ?? '';
    String? message;
    if (tagId.isEmpty) {
      message = l10n.seasonProgrammesChooseTag;
    } else if (widget.takenTagIds.contains(tagId)) {
      message = l10n.seasonProgrammesTagTaken;
    } else if (templateId.isEmpty) {
      message = l10n.seasonProgrammesChooseTemplate;
    } else if (_days.isEmpty) {
      message = l10n.seasonProgrammesChooseDay;
    }
    if (message != null) {
      DialogManager.showSnackBar(
        context: context,
        message: message,
        isError: true,
      );
      return;
    }
    Navigator.pop(
      context,
      SeasonProgrammeLine(
        postTagId: tagId,
        dayTemplateId: templateId,
        daysOfWeek: _days,
        horizonWeeks: _horizon,
        enabled: _enabled,
        eventTypePostId: widget.existing?.eventTypePostId,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final tags = seasonActiveTags(widget.tags);
    final templates =
        seasonServiceTemplates(widget.templates, widget.locationName);
    final tagValue = tags.any((tag) => tag.id == _tagId) ? _tagId : null;
    final templateValue =
        templates.any((template) => template.id == _templateId)
            ? _templateId
            : null;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(
          widget.existing == null
              ? l10n.seasonProgrammesNewService
              : l10n.seasonProgrammesEditService,
        ),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
      ),
      body: ResponsiveContent(
        narrowPadding: 16,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
          children: [
            if (tags.isEmpty)
              Text(l10n.seasonProgrammesChooseTag)
            else
              DropdownButtonFormField<String>(
                key: ValueKey('tag-$tagValue'),
                initialValue: tagValue,
                decoration: seasonFieldDecoration(
                  l10n.seasonProgrammesPostTag,
                  icon: Icons.label_outline,
                ),
                items: [
                  for (final tag in tags)
                    DropdownMenuItem(value: tag.id, child: Text(tag.name)),
                ],
                onChanged: widget.lockTag
                    ? null
                    : (value) => setState(() => _tagId = value),
              ),
            const SizedBox(height: 16),
            if (templates.isEmpty)
              Text(l10n.seasonProgrammesNoTemplates)
            else
              DropdownButtonFormField<String>(
                key: ValueKey('template-$templateValue'),
                initialValue: templateValue,
                decoration: seasonFieldDecoration(
                  l10n.seasonProgrammesDayTemplate,
                  icon: Icons.newspaper_outlined,
                ),
                items: [
                  for (final template in templates)
                    DropdownMenuItem(
                      value: template.id,
                      child: Text(template.title),
                    ),
                ],
                onChanged: (value) => setState(() => _templateId = value),
              ),
            const SizedBox(height: 20),
            SeasonWeekdayField(
              label: l10n.seasonProgrammesDays,
              days: _days,
              onChanged: (days) => setState(() => _days = days),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<int>(
              key: ValueKey('horizon-$_horizon'),
              initialValue: _horizon,
              decoration: seasonFieldDecoration(
                l10n.seasonProgrammesWeeksAhead,
                icon: Icons.date_range_outlined,
              ),
              items: [
                for (var weeks = SeasonProgrammeLine.minHorizonWeeks;
                    weeks <= SeasonProgrammeLine.maxHorizonWeeks;
                    weeks++)
                  DropdownMenuItem(
                    value: weeks,
                    child: Text(l10n.seasonProgrammesWeeksValue(weeks)),
                  ),
              ],
              onChanged: (value) {
                if (value == null) return;
                setState(() => _horizon = value);
              },
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(widget.enabledLabel),
              value: _enabled,
              onChanged: (value) => setState(() => _enabled = value),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _save,
              child: Text(l10n.seasonProgrammesSave),
            ),
          ],
        ),
      ),
    );
  }
}
