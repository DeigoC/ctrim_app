import 'package:flutter/material.dart';

import '../../../models/event/event_head.dart';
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
    this.eventTypeCandidates,
  });

  final String locationName;
  final List<PostTag> tags;
  final List<PostTemplate> templates;
  final Set<String> takenTagIds;
  final String enabledLabel;
  final SeasonProgrammeLine? existing;
  final bool lockTag;

  /// When set, the line can attach an undated period post under the season.
  /// Null hides that choice (package lines, or a season that is still being created).
  final List<EventHead>? eventTypeCandidates;

  @override
  State<SeasonProgrammeLinePage> createState() =>
      _SeasonProgrammeLinePageState();
}

class _SeasonProgrammeLinePageState extends State<SeasonProgrammeLinePage> {
  String? _tagId;
  String? _containerTemplateId;
  String? _templateId;
  List<int> _days = const [];
  int _horizon = SeasonProgrammeLine.defaultHorizonWeeks;
  bool _enabled = true;
  bool _attachEventType = false;
  String? _eventTypeId;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _tagId = existing?.postTagId;
    _containerTemplateId = existing?.containerTemplateId;
    _templateId = existing?.dayTemplateId;
    _days = List<int>.from(existing?.daysOfWeek ?? const []);
    _horizon =
        existing?.horizonWeeks ?? SeasonProgrammeLine.defaultHorizonWeeks;
    _enabled = existing?.enabled ?? true;
    _attachEventType = existing?.hasEventTypePost ?? false;
    _eventTypeId = existing?.eventTypePostId;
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
    } else if (widget.eventTypeCandidates != null && _attachEventType) {
      final eventTypeId = _eventTypeId?.trim() ?? '';
      final kept = eventTypeId.isNotEmpty &&
          eventTypeId == widget.existing?.eventTypePostId;
      final known = widget.eventTypeCandidates!.any(
        (head) => head.id == eventTypeId,
      );
      if (eventTypeId.isEmpty || (!known && !kept)) {
        message = l10n.seasonProgrammesNeedEventType;
      }
    }
    if (message != null) {
      DialogManager.showSnackBar(
        context: context,
        message: message,
        isError: true,
      );
      return;
    }
    final attaching = widget.eventTypeCandidates != null && _attachEventType;
    Navigator.pop(
      context,
      SeasonProgrammeLine(
        postTagId: tagId,
        containerTemplateId: _containerTemplateId,
        dayTemplateId: templateId,
        daysOfWeek: _days,
        horizonWeeks: _horizon,
        enabled: _enabled,
        eventTypePostId: attaching
            ? _eventTypeId
            : widget.eventTypeCandidates == null
                ? widget.existing?.eventTypePostId
                : null,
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
    final containerTemplates = [...templates];
    final currentContainer = _containerTemplateId;
    if (currentContainer != null &&
        !containerTemplates.any((template) => template.id == currentContainer)) {
      for (final template in widget.templates) {
        if (template.id != currentContainer) continue;
        containerTemplates.insert(0, template);
        break;
      }
    }
    final tagValue = tags.any((tag) => tag.id == _tagId) ? _tagId : null;
    final templateValue =
        templates.any((template) => template.id == _templateId)
            ? _templateId
            : null;
    final containerValue = containerTemplates.any(
      (template) => template.id == _containerTemplateId,
    )
        ? _containerTemplateId
        : null;
    final candidates = widget.eventTypeCandidates;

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
                key: ValueKey('container-${containerValue ?? ''}'),
                initialValue: containerValue ?? '',
                decoration: seasonFieldDecoration(
                  l10n.seasonProgrammesContainerTemplate,
                  helper: l10n.seasonProgrammesContainerTemplateHelp,
                  icon: Icons.dashboard_customize_outlined,
                ),
                items: [
                  DropdownMenuItem(
                    value: '',
                    child: Text(l10n.seasonProgrammesTagDefault),
                  ),
                  for (final template in containerTemplates)
                    DropdownMenuItem(
                      value: template.id,
                      child: Text(template.title),
                    ),
                ],
                onChanged: (value) => setState(() {
                  final id = value?.trim() ?? '';
                  _containerTemplateId = id.isEmpty ? null : id;
                }),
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
            if (candidates != null) ...[
              const SizedBox(height: 20),
              Text(
                l10n.seasonProgrammesEventTypePost,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              SeasonCreateOrAttach(
                attach: _attachEventType,
                createLabel: l10n.seasonProgrammesCreatePost,
                attachLabel: l10n.seasonProgrammesAttachPost,
                onChanged: (choice) => setState(() {
                  _attachEventType = choice == SeasonPostChoice.attach;
                  if (!_attachEventType) _eventTypeId = null;
                }),
              ),
              if (_attachEventType ||
                  widget.existing?.hasEventTypePost == true) ...[
                const SizedBox(height: 8),
                Text(
                  _attachEventType
                      ? l10n.seasonProgrammesAttachKeepsChildren
                      : l10n.seasonProgrammesTemplateFutureOnly,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
              if (_attachEventType) ...[
                const SizedBox(height: 12),
                if (_eventTypeId != null &&
                    !candidates.any((head) => head.id == _eventTypeId)) ...[
                  Text(l10n.seasonProgrammesEventTypeKept),
                  const SizedBox(height: 12),
                ],
                if (candidates.isEmpty)
                  Text(l10n.seasonProgrammesNoEventTypes)
                else
                  SeasonHeadDropdown(
                    label: l10n.seasonProgrammesEventTypePost,
                    heads: candidates,
                    value: _eventTypeId,
                    icon: Icons.account_tree_outlined,
                    onChanged: (value) => setState(() => _eventTypeId = value),
                  ),
              ],
            ] else if (widget.existing?.hasEventTypePost == true) ...[
              const SizedBox(height: 12),
              Text(
                l10n.seasonProgrammesTemplateFutureOnly,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
              ),
            ],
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
