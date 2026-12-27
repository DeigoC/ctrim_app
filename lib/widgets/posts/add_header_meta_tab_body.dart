import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/event/event_attendance.dart';
import '../../pages/events/edit_event_date_location_page.dart';
import '../../pages/personal/select_users_page.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/cell_group_roster_helpers.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/event_context.dart';
import '../../utility/notifications/broadcast_audience.dart';
import '../../utility/notifications/event_notification_copy.dart';
import '../../utility/notifications/notification_topics.dart';
import '../../utility/placeholder_user_permissions.dart';
import '../catalog/cell_group_picker.dart';
import '../catalog/post_tag_picker.dart';
import '../my_avatar_stack.dart';
import 'lead_speaker_field.dart';

class AddEventHeadMeta extends StatefulWidget {
  const AddEventHeadMeta({
    super.key,
    required this.tecTitle,
    required this.tecSubtitle,
    required this.onRequiredFieldChange,
    required this.eventContext,
    this.showNotificationControls = true,
    this.showPastAttendancePicker = false,
    this.allowSelfAsContributor = false,
    this.showWhenWhereRow = false,
    this.scrollable = true,
    this.expectedPresetBar,
    this.onExpectedAttendeesChanged,
  });
  final TextEditingController tecTitle, tecSubtitle;
  final EventContext eventContext;
  final Function(String) onRequiredFieldChange;

  /// When false (template editor), omit send-time notify toggles.
  final bool showNotificationControls;

  /// When true, a past event date shows who-attended selection on this draft.
  final bool showPastAttendancePicker;

  /// When true (template editor), the signed-in user can be chosen as a
  /// contributor. Templates reuse [EventContext.adding], which sets the editor
  /// as author, and posts normally exclude the author from contributors.
  final bool allowSelfAsContributor;

  /// Create draft: quiet when / where row that opens Date & location.
  final bool showWhenWhereRow;

  /// When false, the parent (template Header [ListView]) owns scrolling.
  final bool scrollable;

  /// Optional bar above expected attendees (template expected-attendance presets).
  final Widget? expectedPresetBar;

  /// Called after expected attendees change (template editor flushes presets).
  final VoidCallback? onExpectedAttendeesChanged;

  @override
  State<AddEventHeadMeta> createState() => _AddEventHeadMetaState();
}

class _AddEventHeadMetaState extends State<AddEventHeadMeta> {
  String? _selectedSubtitle;
  String? _selectedHeadMediaSrc;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appContext = Provider.of<AppContext>(context);
    final availableSubtitles = widget.eventContext.templateSubtitles;
    final hasSubtitles =
        availableSubtitles != null && availableSubtitles.isNotEmpty;
    final headMediaPool = widget.eventContext.templateHeadMediaPool;
    final hasHeadMediaPool = headMediaPool != null && headMediaPool.isNotEmpty;
    final relatedOpen = widget.eventContext.metadata.isPeriodParent ||
        (widget.eventContext.metadata.parentID?.isNotEmpty ?? false);

    final children = <Widget>[
      _DraftSectionCard(
        icon: Icons.title,
        title: l10n.postDraftBasics,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: widget.tecTitle,
              maxLength: 64,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.postDraftTitleLabel,
                hintText: l10n.postDraftTitleHint,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.short_text),
              ),
              onChanged: widget.onRequiredFieldChange,
            ),
            if (hasSubtitles) ...[
              const SizedBox(height: 12),
              Text(
                l10n.postDraftTemplateSubtitles,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              _buildSubtitleSelectorContent(availableSubtitles, l10n),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: widget.tecSubtitle,
              onChanged: widget.onRequiredFieldChange,
              maxLength: 128,
              maxLines: null,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.postDraftSubtitleLabel,
                hintText: l10n.postDraftSubtitleHint,
                border: const OutlineInputBorder(),
                prefixIcon: const Icon(Icons.notes),
                alignLabelWithHint: true,
              ),
            ),
            if (hasHeadMediaPool) ...[
              const SizedBox(height: 12),
              Text(
                l10n.postDraftTemplateCover,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(height: 8),
              _buildHeadMediaPoolSelector(headMediaPool, l10n),
            ],
          ],
        ),
      ),
      if (widget.showWhenWhereRow) ...[
        const SizedBox(height: 12),
        _buildWhenWhereRow(l10n),
      ],
      const SizedBox(height: 12),
      PostTagPicker(
        allTags: appContext.allPostTags,
        selectedTagIDs: Set<String>.from(widget.eventContext.head.tagIDs),
        onChanged: (selected) => _onTagsChanged(appContext, selected),
      ),
      const SizedBox(height: 12),
      CellGroupPicker(
        allGroups: appContext.allCellGroups,
        selectedCellGroupIDs:
            Set<String>.from(widget.eventContext.head.cellGroupIDs),
        onChanged: (selected) {
          setState(() {
            widget.eventContext.applyCellGroupIDs(selected.toList());
          });
        },
      ),
      const SizedBox(height: 12),
      _DraftSectionCard(
        icon: Icons.record_voice_over_outlined,
        title: l10n.postDraftSpeakers,
        child: LeadSpeakerField(
          eventContext: widget.eventContext,
          onChanged: () {
            setState(() {});
            widget.onRequiredFieldChange('');
          },
        ),
      ),
      const SizedBox(height: 12),
      _buildContributorSection(appContext, l10n),
      const SizedBox(height: 12),
      if (widget.showPastAttendancePicker && widget.eventContext.head.isRecent)
        _buildAttendedSection(appContext, l10n)
      else
        _buildExpectedAttendeesSection(appContext, l10n),
      const SizedBox(height: 12),
      _buildMoreSection(appContext, l10n, initiallyExpanded: relatedOpen),
    ];

    final padding = widget.scrollable
        ? const EdgeInsets.fromLTRB(12, 12, 12, 96)
        : const EdgeInsets.fromLTRB(4, 12, 4, 16);
    final column = Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );

    if (!widget.scrollable) return column;
    return SingleChildScrollView(child: column);
  }

  Widget _buildWhenWhereRow(AppLocalizations l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final head = widget.eventContext.head;
    final program = widget.eventContext.program;
    final eventDate = head.eventDate;

    String whenLine;
    if (eventDate == null) {
      whenLine = l10n.postDraftNoDate;
    } else if (program.allDay) {
      whenLine =
          '${EventNotificationCopy.formatEventDate(eventDate)} · ${l10n.postDraftAllDay}';
    } else if (program.finishTime != null) {
      whenLine =
          '${EventNotificationCopy.formatEventDateTime(eventDate)} – ${EventNotificationCopy.formatEventTime(program.finishTime!)}';
    } else {
      whenLine = EventNotificationCopy.formatEventDateTime(eventDate);
    }

    final address = program.address.trim();
    final whereLine = program.online
        ? (address.isEmpty
            ? l10n.postDraftWhenWhereOnline
            : '${l10n.postDraftWhenWhereOnline} · $address')
        : (address.isEmpty ? head.location : '${head.location} · $address');

    return Material(
      color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: _onWhenWhereTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            children: [
              Icon(Icons.event_outlined, color: colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      whenLine,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      eventDate == null && address.isEmpty
                          ? l10n.postDraftWhenWhereHint
                          : whereLine,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onWhenWhereTap() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            EditEventDateLocationPage(eventContext: widget.eventContext),
      ),
    );
    if (!mounted) return;
    setState(() {});
    widget.onRequiredFieldChange('');
  }

  Widget _buildHeadMediaPoolSelector(
      List<Map<String, dynamic>> pool, AppLocalizations l10n) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 96,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: pool.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, index) {
              final item = pool[index];
              final bool isSelected = _selectedHeadMediaSrc == item['src'];
              final bool isVideo = item['type'] == 'vid';
              final String? thumbnailSrc = item['thumbnailSrc'];
              final String src = item['src'] ?? '';
              final displaySrc = isVideo ? thumbnailSrc : src;

              return GestureDetector(
                onTap: () => _applyHeadMediaItem(item),
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 96,
                        height: 96,
                        child: displaySrc != null && displaySrc.isNotEmpty
                            ? Image.network(displaySrc,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) =>
                                    _headMediaFallback(isVideo))
                            : _headMediaFallback(isVideo),
                      ),
                    ),
                    if (isSelected)
                      Positioned.fill(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.35),
                            child: const Icon(Icons.check_circle,
                                color: Colors.white, size: 28),
                          ),
                        ),
                      ),
                    if (isVideo)
                      Positioned(
                        bottom: 4,
                        right: 4,
                        child: Icon(Icons.videocam,
                            size: 16,
                            color: Colors.white.withValues(alpha: 0.85)),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton.icon(
            onPressed: () {
              final random = Random();
              _applyHeadMediaItem(pool[random.nextInt(pool.length)]);
            },
            icon: const Icon(Icons.shuffle, size: 18),
            label: Text(l10n.postDraftRandom),
          ),
        ),
      ],
    );
  }

  Widget _headMediaFallback(bool isVideo) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: Icon(
        isVideo ? Icons.videocam_outlined : Icons.image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  void _applyHeadMediaItem(Map<String, dynamic> item) {
    widget.eventContext.head.replaceKeyGraphic(
      type: item['type']!,
      src: item['src']!,
      title: item['title'] ?? '',
      thumbnail: item['thumbnailSrc'] ?? '',
    );
    setState(() => _selectedHeadMediaSrc = item['src']);
    widget.onRequiredFieldChange('');
  }

  Widget _buildSubtitleSelectorContent(
      List<String> availableSubtitles, AppLocalizations l10n) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dropdown = DropdownButtonFormField<String>(
          initialValue: _selectedSubtitle,
          decoration: InputDecoration(
            labelText: l10n.postDraftSelectSubtitle,
            border: const OutlineInputBorder(),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          ),
          isExpanded: true,
          selectedItemBuilder: (BuildContext context) {
            return availableSubtitles.map<Widget>((String subtitle) {
              return Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              );
            }).toList();
          },
          items: availableSubtitles.asMap().entries.map((entry) {
            final index = entry.key;
            final subtitle = entry.value;
            final isLast = index == availableSubtitles.length - 1;
            return DropdownMenuItem<String>(
              value: subtitle,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                decoration: BoxDecoration(
                  border: isLast
                      ? null
                      : Border(
                          bottom: BorderSide(
                            color: Theme.of(context)
                                .colorScheme
                                .outlineVariant
                                .withValues(alpha: 0.5),
                            width: 1,
                          ),
                        ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.format_quote,
                      size: 16,
                      color: Theme.of(context)
                          .colorScheme
                          .primary
                          .withValues(alpha: 0.6),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 14, height: 1.4),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              setState(() {
                _selectedSubtitle = value;
                widget.tecSubtitle.text = value;
                widget.onRequiredFieldChange(value);
              });
            }
          },
        );

        void pickRandom() {
          final random = Random();
          final randomSubtitle =
              availableSubtitles[random.nextInt(availableSubtitles.length)];
          setState(() {
            _selectedSubtitle = randomSubtitle;
            widget.tecSubtitle.text = randomSubtitle;
            widget.onRequiredFieldChange(randomSubtitle);
          });
        }

        if (constraints.maxWidth < 400) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              dropdown,
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: pickRandom,
                icon: const Icon(Icons.shuffle, size: 18),
                label: Text(l10n.postDraftRandom),
              ),
            ],
          );
        }

        return Row(
          children: [
            Expanded(child: dropdown),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.shuffle),
              tooltip: l10n.postDraftRandom,
              onPressed: pickRandom,
            ),
          ],
        );
      },
    );
  }

  Widget _buildContributorSection(
      AppContext appContext, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final contributorCount =
        widget.eventContext.metadata.contributorUIDs.length;

    return _DraftSectionCard(
      icon: Icons.people_outline,
      title: l10n.postDraftContributors,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (contributorCount == 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8.0),
              child: Text(
                l10n.postDraftNoContributors,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            )
          else ...[
            MyAvatarStack(
              users: appContext.allUsers
                  .where((e) => widget.eventContext.metadata.contributorUIDs
                      .contains(e.id))
                  .toList(),
              appDir: appContext.appDir,
            ),
            const SizedBox(height: 8),
            Text(
              l10n.postDraftContributorCount(contributorCount),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _onManageContributorsTap,
            icon: const Icon(Icons.group, size: 18),
            label: Text(l10n.selectUsersManageContributors),
          ),
        ],
      ),
    );
  }

  Widget _buildExpectedAttendeesSection(
    AppContext appContext,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final expected = widget.eventContext.expectedAttendeeUserIDs;
    final users =
        appContext.allUsers.where((u) => expected.contains(u.id)).toList();
    final hasLinkedCellGroups =
        widget.eventContext.head.cellGroupIDs.isNotEmpty;

    return _DraftSectionCard(
      icon: Icons.checklist_outlined,
      title: l10n.postDraftExpectedAttendees,
      helper: l10n.postDraftExpectedHelper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.expectedPresetBar != null) ...[
            widget.expectedPresetBar!,
            const SizedBox(height: 12),
          ],
          if (expected.isEmpty)
            Text(
              l10n.postDraftNoneSet,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            )
          else ...[
            MyAvatarStack(users: users, appDir: appContext.appDir),
            const SizedBox(height: 8),
            Text(
              l10n.postDraftExpectedCount(expected.length),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _onManageExpectedAttendeesTap,
            icon: const Icon(Icons.checklist, size: 18),
            label: Text(l10n.postDraftManageExpected),
          ),
          if (hasLinkedCellGroups) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _seedExpectedFromLinkedCellGroups,
              icon: const Icon(Icons.groups_outlined, size: 18),
              label: Text(l10n.postDraftFillFromCellGroup),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttendedSection(
    AppContext appContext,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final attendedIds = widget.eventContext.draftAttendees
        .map((entry) => entry.userId)
        .whereType<String>()
        .toList();
    final users =
        appContext.allUsers.where((u) => attendedIds.contains(u.id)).toList();

    return _DraftSectionCard(
      icon: Icons.how_to_reg_outlined,
      title: l10n.postDraftWhoAttended,
      helper: l10n.postDraftWhoAttendedHelper,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (attendedIds.isEmpty)
            Text(
              l10n.postDraftNoneSelected,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            )
          else ...[
            MyAvatarStack(users: users, appDir: appContext.appDir),
            const SizedBox(height: 8),
            Text(
              l10n.postDraftAttendedCount(attendedIds.length),
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: _onSelectAttendeesTap,
            icon: const Icon(Icons.how_to_reg_outlined, size: 18),
            label: Text(l10n.postDraftSelectWhoAttended),
          ),
        ],
      ),
    );
  }

  Widget _buildMoreSection(
    AppContext appContext,
    AppLocalizations l10n, {
    required bool initiallyExpanded,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final bool isPeriodParent = widget.eventContext.metadata.isPeriodParent;
    final parentID = widget.eventContext.metadata.parentID;
    final parentHead = parentID == null || parentID.isEmpty
        ? null
        : appContext.headById(parentID);

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        leading: Icon(Icons.tune, color: colorScheme.onSurfaceVariant),
        title: Text(
          l10n.titleDetailsMoreOptions,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          widget.showNotificationControls
              ? l10n.postDraftMoreCreateSubtitle
              : l10n.postDraftMoreTemplateSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(
              isPeriodParent ? Icons.flag : Icons.flag_outlined,
              color: isPeriodParent
                  ? colorScheme.primary
                  : colorScheme.onSurfaceVariant,
            ),
            title: Text(l10n.postPeriodParentTitle),
            subtitle: Text(l10n.postPeriodParentSubtitle),
            value: isPeriodParent,
            onChanged: (value) {
              setState(() => widget.eventContext.applyIsPeriodParent(value));
              widget.onRequiredFieldChange('');
            },
          ),
          if (parentID != null && parentID.isNotEmpty) ...[
            const Divider(height: 24),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.account_tree_outlined,
                  color: colorScheme.onSurfaceVariant),
              title: Text(l10n.postDraftParentLinked),
              subtitle: Text(
                parentHead?.title ?? l10n.postDraftParentMissing,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          if (widget.showNotificationControls) ...[
            const Divider(height: 24),
            ..._buildNotificationControls(appContext, l10n),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildNotificationControls(
      AppContext appContext, AppLocalizations l10n) {
    final location = widget.eventContext.head.location;
    final notifyBroadcast = widget.eventContext.notifyBroadcast;
    final includeUmbrella = BroadcastAudience.includesLocationUmbrella(
      topics: widget.eventContext.metadata.topics,
      locationName: location,
    );
    final audience = BroadcastAudience.resolveFromPost(
      location: location,
      includeLocationUmbrella: includeUmbrella,
    );

    return [
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.postDraftNotifyBroadcast),
        subtitle: notifyBroadcast
            ? Text(
                audience.isEmpty
                    ? l10n.postDraftNotifyChooseAudience
                    : l10n.postDraftWillNotify(
                        BroadcastAudience.describe(audience)),
              )
            : null,
        value: notifyBroadcast,
        onChanged: (newState) => _onNotifyBroadcastChange(newState!),
      ),
      if (notifyBroadcast)
        Padding(
          padding: const EdgeInsets.only(left: 16),
          child: CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(NotificationTopics.locationUmbrellaLabel(location)),
            subtitle: Text(l10n.postDraftAllLocationUpdates(location)),
            value: includeUmbrella,
            onChanged: (newState) =>
                _onNotifyLocationUmbrellaChange(appContext, newState!),
          ),
        ),
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(l10n.postDraftNotifyScheduled),
        value: widget.eventContext.notifyScheduledMembers,
        onChanged: (newState) => _onNotifyScheduledMembersChange(newState!),
      ),
    ];
  }

  Future<void> _seedExpectedFromLinkedCellGroups() async {
    final cgIds = widget.eventContext.head.cellGroupIDs;
    if (cgIds.isEmpty) return;

    List<String>? seededIds;
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: AppLocalizations.of(context)!.postDraftFillingFromCellGroup,
      action: () async {
        final ids = <String>{
          ...widget.eventContext.expectedAttendeeUserIDs,
        };
        ids.addAll(
          await CellGroupRosterHelpers.fetchActiveLinkedUserIds(cgIds),
        );
        seededIds = ids.toList();
      },
    );
    if (!ok || seededIds == null || !mounted) return;
    setState(() {
      widget.eventContext.applyExpectedAttendeeUserIDs(seededIds!);
    });
    widget.onExpectedAttendeesChanged?.call();
  }

  Future<void> _onManageExpectedAttendeesTap() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectUsersPage(
          selectedUIDs:
              List<String>.from(widget.eventContext.expectedAttendeeUserIDs),
          title: l10n.postDraftExpectedAttendees,
          includeCurrentUser: true,
          includePlaceholders: true,
          allowCellGroupBulkSelect: true,
          allowCreatePlaceholder: canCreatePlaceholderUser(
            actor: appContext.currentUser,
            postAuthorUid: widget.eventContext.metadata.authorUID,
          ),
          postIdForPlaceholderCreate: widget.eventContext.id,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      widget.eventContext.applyExpectedAttendeeUserIDs(result);
    });
    widget.onExpectedAttendeesChanged?.call();
  }

  Future<void> _onSelectAttendeesTap() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final l10n = AppLocalizations.of(context)!;
    final selected = widget.eventContext.draftAttendees
        .map((entry) => entry.userId)
        .whereType<String>()
        .toList();
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectUsersPage(
          selectedUIDs: selected,
          title: l10n.postDraftWhoAttended,
          includeCurrentUser: true,
          includePlaceholders: true,
          allowCreatePlaceholder: canCreatePlaceholderUser(
            actor: appContext.currentUser,
            postAuthorUid: widget.eventContext.metadata.authorUID,
          ),
          postIdForPlaceholderCreate: widget.eventContext.id,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final byId = {
      for (final entry in widget.eventContext.draftAttendees)
        if (entry.userId != null) entry.userId!: entry,
    };
    final next = <AttendeeEntry>[];
    for (final uid in result) {
      final existing = byId[uid];
      if (existing != null) {
        next.add(existing);
        continue;
      }
      final user = appContext.userById(uid);
      next.add(AttendeeEntry.user(
        userId: uid,
        displayName: user?.fullname ?? uid,
        addedBy: appContext.currentUser.id,
      ));
    }
    setState(() {
      widget.eventContext.applyDraftAttendees(next);
    });
  }

  Future<void> _onManageContributorsTap() async {
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectUsersPage(
          selectedUIDs:
              List<String>.from(widget.eventContext.metadata.contributorUIDs),
          excludedUIDs: widget.allowSelfAsContributor
              ? const <String>[]
              : [widget.eventContext.metadata.authorUID],
          includeCurrentUser: widget.allowSelfAsContributor,
          title: AppLocalizations.of(context)!.selectUsersContributorsTitle,
          allowCreatePlaceholder: canCreatePlaceholderUser(
            actor: Provider.of<AppContext>(context, listen: false).currentUser,
            postAuthorUid: widget.eventContext.metadata.authorUID,
          ),
          postIdForPlaceholderCreate: widget.eventContext.id,
        ),
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      widget.eventContext.applyContributorUIDs(result);
    });
  }

  void _onNotifyBroadcastChange(final bool newState) {
    setState(() {
      widget.eventContext.setNotifyBroadcast(newState);
    });
  }

  void _onTagsChanged(final AppContext appContext, final Set<String> selected) {
    setState(() {
      widget.eventContext.applyTagIDs(selected.toList());
    });
  }

  void _onNotifyLocationUmbrellaChange(
      final AppContext appContext, final bool include) {
    setState(() {
      widget.eventContext.syncNotificationTopics(
        includeLocationUmbrella: include,
      );
    });
  }

  void _onNotifyScheduledMembersChange(final bool newState) {
    setState(() {
      widget.eventContext.setNotifyScheduledMembers(newState);
    });
  }
}

/// Section card matching Title & details (header strip + body).
class _DraftSectionCard extends StatelessWidget {
  const _DraftSectionCard({
    required this.icon,
    required this.title,
    required this.child,
    this.helper,
  });

  final IconData icon;
  final String title;
  final String? helper;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
            child: Row(
              children: [
                Icon(icon, size: 18, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (helper != null) ...[
                  Text(
                    helper!,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                ],
                child,
              ],
            ),
          ),
        ],
      ),
    );
  }
}
