import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../firebase/db_managers/post_template_db_manager.dart';
import '../../../models/post_template.dart';
import '../../../src/localization/app_localizations.dart';
import '../../../utility/app_context.dart';
import '../../../utility/notifications/broadcast_audience.dart';
import '../../../utility/dialog_manager.dart';
import '../../../utility/event_context.dart';
import '../../../utility/cache/local_data_manager.dart';
import '../../../utility/network_image_helper.dart';
import '../../../utility/notifications/notification_topics.dart';
import '../../../utility/post_template_mapper.dart';
import '../../../utility/weekday_copy.dart';
import '../../../utility/responsive_layout.dart';
import '../../../utility/user_activity_messages.dart';
import '../../../utility/user_activity_recorder.dart';
import '../../../widgets/common/app_dialog.dart';
import '../../../widgets/posts/add_header_meta_tab_body.dart';
import '../../../widgets/posts/expected_attendance_preset_picker.dart';
import '../../../widgets/posts/schedule_preset_picker.dart';
import '../../../widgets/posts/template_edit_sheet.dart';
import '../../../widgets/posts/template_log_dialog.dart';
import '../../../widgets/posts/view_all_programs.dart';
import '../../../widgets/posts/view_event_media_tab.dart';
import '../../../widgets/posts/view_post_body.dart';
import '../../../widgets/role_access_gate.dart';
import '../add_media_file_page.dart';
import '../arrange_schedule_page.dart';
import '../edit_program_role_page.dart';
import '../edit_body_page.dart';
import '../edit_gallery_page.dart';
import 'view_template_logs_page.dart';

class EditTemplatePage extends StatefulWidget {
  const EditTemplatePage(
      {super.key, required this.eventContext, required this.oldTemplate});
  final EventContext eventContext;
  final PostTemplate oldTemplate;

  @override
  State<EditTemplatePage> createState() => _EditTemplatePageState();
}

class _EditTemplatePageState extends State<EditTemplatePage>
    with SingleTickerProviderStateMixin {
  late final AppContext _appContext;
  late final TabController _tabController;
  late final TextEditingController _tecTitle, _tecSubtitle;
  late final List<String> _subtitles;
  late List<int> _defaultDaysOfWeek;
  late List<Map<String, dynamic>> _headMediaPool, _bodyMediaPool;
  late PostTemplateCategory _category;
  late final PostTemplateCategory _initialCategory;
  late List<SchedulePreset> _presets;
  late final String _initialPresetSignature;
  int _selectedPresetIndex = 0;
  bool _presetsDirty = false;
  late List<ExpectedAttendancePreset> _expectedPresets;
  late final String _initialExpectedPresetSignature;
  int _selectedExpectedPresetIndex = 0;
  bool _expectedPresetsDirty = false;
  bool _allowPop = false;
  bool _isSaved = false;

  late final String _initialTitle;
  late final String _initialSubtitle;
  late final List<String> _initialSubtitles;
  late final List<int> _initialDefaultDaysOfWeek;
  late final List<String> _initialHeadPoolSrcs;
  late final List<String> _initialBodyPoolSrcs;
  late final List<String> _initialTagIDs;
  late final List<String> _initialCellGroupIDs;
  late final List<String> _initialExpectedAttendeeUserIDs;
  late final List<String> _initialContributorUIDs;
  late final String _initialLocation;
  late final List<String> _initialLeadSpeakerUIDs;
  late final bool _initialIsPeriodParent;
  late bool _defaultNotifyLocation;
  late final bool _initialDefaultNotifyLocation;

  static const int _aboutTabIndex = 1;
  static const int _scheduleTabIndex = 2;
  static const int _mediaTabIndex = 3;

  void _popRouteAfterAllowing() {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void initState() {
    _appContext = Provider.of<AppContext>(context, listen: false);
    _tabController = TabController(length: 4, vsync: this);
    _tecTitle = TextEditingController(text: widget.eventContext.head.title);
    _tecSubtitle =
        TextEditingController(text: widget.eventContext.head.subtitle);
    _subtitles = List<String>.from(widget.oldTemplate.subtitles);
    _defaultDaysOfWeek = List<int>.from(widget.oldTemplate.defaultDaysOfWeek);
    _headMediaPool = widget.oldTemplate.headMediaPool
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    _bodyMediaPool = widget.oldTemplate.bodyMediaPool
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    _initialTitle = _tecTitle.text;
    _initialSubtitle = _tecSubtitle.text;
    _initialSubtitles = List<String>.from(_subtitles);
    _initialDefaultDaysOfWeek = List<int>.from(_defaultDaysOfWeek);
    _initialHeadPoolSrcs =
        _headMediaPool.map((e) => (e['src'] as String?) ?? '').toList();
    _initialBodyPoolSrcs =
        _bodyMediaPool.map((e) => (e['src'] as String?) ?? '').toList();
    _initialTagIDs = List<String>.from(widget.oldTemplate.tagIDs);
    _initialCellGroupIDs = List<String>.from(widget.oldTemplate.cellGroupIDs);
    _initialExpectedAttendeeUserIDs =
        List<String>.from(widget.oldTemplate.expectedAttendeeUserIDs);
    _initialContributorUIDs =
        List<String>.from(widget.oldTemplate.contributors);
    _initialLocation = widget.oldTemplate.location;
    _initialLeadSpeakerUIDs =
        List<String>.from(widget.oldTemplate.leadSpeakerUIDs);
    _initialIsPeriodParent = widget.oldTemplate.isPeriodParent;
    _category = widget.oldTemplate.category;
    _initialCategory = _category;
    _defaultNotifyLocation = BroadcastAudience.includesLocationUmbrella(
      topics: widget.oldTemplate.topics,
      locationName: widget.oldTemplate.location,
    );
    _initialDefaultNotifyLocation = _defaultNotifyLocation;
    _presets = widget.oldTemplate.schedulePresets.isEmpty
        ? [SchedulePreset.emptyDefault()]
        : widget.oldTemplate.schedulePresets.map((p) => p.copy()).toList();
    _initialPresetSignature = _presetSignature(_presets);
    _expectedPresets = widget.oldTemplate.expectedAttendancePresets.isEmpty
        ? [ExpectedAttendancePreset.emptyDefault()]
        : widget.oldTemplate.expectedAttendancePresets
            .map((p) => p.copy())
            .toList();
    _initialExpectedPresetSignature =
        _expectedPresetSignature(_expectedPresets);
    super.initState();
  }

  bool _hasUnsavedChanges() {
    if (widget.eventContext.canSaveTheEditing) return true;
    if (_tecTitle.text.trim() != _initialTitle.trim()) return true;
    if (_tecSubtitle.text.trim() != _initialSubtitle.trim()) return true;
    if (_defaultDaysOfWeek.join(',') != _initialDefaultDaysOfWeek.join(',')) {
      return true;
    }
    if (!_sameStringLists(_subtitles, _initialSubtitles)) return true;
    if (!_sameStringLists(
      _headMediaPool.map((e) => (e['src'] as String?) ?? '').toList(),
      _initialHeadPoolSrcs,
    )) {
      return true;
    }
    if (!_sameStringLists(
      _bodyMediaPool.map((e) => (e['src'] as String?) ?? '').toList(),
      _initialBodyPoolSrcs,
    )) {
      return true;
    }
    if (!_sameStringLists(widget.eventContext.head.tagIDs, _initialTagIDs))
      return true;
    if (!_sameStringLists(
        widget.eventContext.head.cellGroupIDs, _initialCellGroupIDs)) {
      return true;
    }
    if (!_sameStringLists(
      widget.eventContext.expectedAttendeeUserIDs,
      _initialExpectedAttendeeUserIDs,
    )) {
      return true;
    }
    if (!_sameStringLists(
      widget.eventContext.metadata.contributorUIDs,
      _initialContributorUIDs,
    )) {
      return true;
    }
    if (widget.eventContext.head.location != _initialLocation) return true;
    if (!_sameStringLists(
      widget.eventContext.metadata.leadSpeakerUIDs,
      _initialLeadSpeakerUIDs,
    )) {
      return true;
    }
    if (widget.eventContext.metadata.isPeriodParent != _initialIsPeriodParent)
      return true;
    if (_category != _initialCategory) return true;
    if (_defaultNotifyLocation != _initialDefaultNotifyLocation) return true;
    if (_presetsDirty) return true;
    if (_presetSignature(_presets) != _initialPresetSignature) return true;
    if (_expectedPresetsDirty) return true;
    if (_expectedPresetSignature(_expectedPresets) !=
        _initialExpectedPresetSignature) {
      return true;
    }
    return false;
  }

  String _presetSignature(List<SchedulePreset> presets) =>
      presets.map((p) => '${p.id}:${p.name}').join('|');

  String _expectedPresetSignature(List<ExpectedAttendancePreset> presets) =>
      presets.map((p) => '${p.id}:${p.name}:${p.userIds.join(',')}').join('|');

  bool _sameStringLists(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _tecTitle.dispose();
    _tecSubtitle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RoleAccessGate(
      allow: (user) => user.canManagePostTemplates,
      deniedMessage: AppLocalizations.of(context)!.templateEditorDenied,
      child: PopScope(
        canPop: _allowPop || _isSaved,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop || _allowPop || _isSaved) return;
          if (!_hasUnsavedChanges()) {
            _popRouteAfterAllowing();
            return;
          }
          final shouldPop =
              await DialogManager.discardChanges(context: context);
          if (shouldPop && mounted) {
            _popRouteAfterAllowing();
          }
        },
        child: Scaffold(body: _buildBody()),
      ),
    );
  }

  Widget _buildBody() {
    final double webHorizontalPadding = ResponsiveLayout.horizontalGutter(
        MediaQuery.sizeOf(context).width,
        narrowPadding: 0);

    return NestedScrollView(
        headerSliverBuilder: (_, __) {
          return _buildHeaderSliver(webHorizontalPadding);
        },
        body: Padding(
          padding: EdgeInsets.symmetric(horizontal: webHorizontalPadding),
          child: _buildTabBody(),
        ));
  }

  Widget _buildTabBody() {
    return TabBarView(controller: _tabController, children: [
      _buildHeaderTab(),
      ViewPostBody(
          eventContext: widget.eventContext,
          updateBody: () => _updateBody(),
          currentUID: _appContext.currentUser.id),
      Column(
        children: [
          _buildSchedulePresetBar(),
          Expanded(
            child: ViewAllPrograms(
              key: ValueKey(
                  '${_currentPreset.id}-${widget.eventContext.program.scheduleLayoutSignature}'),
              eventContext: widget.eventContext,
              onProgramChanged: () {
                setState(() {});
                _updateBody();
              },
              isAddingPost: true,
              timeOnlySchedule: true,
            ),
          ),
        ],
      ),
      _buildMediaTab(),
    ]);
  }

  SchedulePreset get _currentPreset => _presets[_selectedPresetIndex];

  Widget _buildSchedulePresetBar() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colorScheme.outlineVariant),
        ),
        child: ListTile(
          leading:
              Icon(Icons.view_timeline_outlined, color: colorScheme.primary),
          title: Text(
            _currentPreset.name,
            style: theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(schedulePresetSubtitle(l10n, _currentPreset)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: l10n.templatePresetDuplicate,
                icon: const Icon(Icons.copy_outlined),
                onPressed: _onDuplicatePreset,
              ),
              PopupMenuButton<_PresetMenuAction>(
                tooltip: l10n.templatePresetActions,
                onSelected: _onPresetMenuAction,
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: _PresetMenuAction.add,
                    child: Text(l10n.templatePresetAddEmpty),
                  ),
                  PopupMenuItem(
                    value: _PresetMenuAction.rename,
                    child: Text(l10n.templateEditorRename),
                  ),
                  if (_presets.length > 1)
                    PopupMenuItem(
                      value: _PresetMenuAction.delete,
                      child: Text(l10n.templateEditorDelete),
                    ),
                  if (_presets.length > 1)
                    PopupMenuItem(
                      value: _PresetMenuAction.switchPreset,
                      child: Text(l10n.templatePresetSwitch),
                    ),
                ],
              ),
            ],
          ),
          onTap: _presets.length > 1 ? _onSwitchPreset : _onRenamePreset,
        ),
      ),
    );
  }

  void _flushSelectedPreset() {
    _presets[_selectedPresetIndex] = PostTemplateMapper.captureProgramAsPreset(
      existing: _currentPreset,
      eventContext: widget.eventContext,
    );
  }

  void _loadPresetAt(int index) {
    _selectedPresetIndex = index;
    PostTemplateMapper.loadSchedulePresetForEditing(
      widget.eventContext,
      _presets[index],
    );
    widget.eventContext.program.ensureUniqueRoleIds();
  }

  Future<void> _onSwitchPreset() async {
    _flushSelectedPreset();
    final l10n = AppLocalizations.of(context)!;
    final selected = await showSchedulePresetPicker(
      context: context,
      presets: _presets,
      selectedId: _currentPreset.id,
      title: l10n.schedulePresetPickerTitle,
      subtitle: l10n.schedulePresetPickerEditSubtitle,
    );
    if (!mounted || selected == null) return;
    final index = _presets.indexWhere((p) => p.id == selected.id);
    if (index < 0 || index == _selectedPresetIndex) return;
    setState(() => _loadPresetAt(index));
  }

  Future<void> _onDuplicatePreset() async {
    _flushSelectedPreset();
    final copy = _currentPreset.copy(
      id: SchedulePreset.newId(),
      name: AppLocalizations.of(context)!.templatesCopyOf(_currentPreset.name),
    );
    setState(() {
      _presets.insert(_selectedPresetIndex + 1, copy);
      _presetsDirty = true;
      _loadPresetAt(_selectedPresetIndex + 1);
    });
  }

  Future<void> _onAddEmptyPreset() async {
    _flushSelectedPreset();
    final preset = SchedulePreset(
      id: SchedulePreset.newId(),
      name: AppLocalizations.of(context)!
          .templatePresetDefaultName(_presets.length + 1),
    );
    setState(() {
      _presets.add(preset);
      _presetsDirty = true;
      _loadPresetAt(_presets.length - 1);
    });
  }

  Future<void> _onRenamePreset() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _SchedulePresetNameDialog(
        title: AppLocalizations.of(context)!.templatePresetRenameTitle,
        initialName: _currentPreset.name,
      ),
    );
    if (!mounted || name == null || name.trim().isEmpty) return;
    setState(() {
      _currentPreset.setName(name.trim());
      _presetsDirty = true;
    });
  }

  Future<void> _onDeletePreset() async {
    if (_presets.length < 2) return;
    final l10n = AppLocalizations.of(context)!;
    final confirm = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.templatePresetDeleteTitle,
      content: l10n.templatePresetDeleteBody(_currentPreset.name),
      confirmText: l10n.templateEditorDelete,
      icon: Icons.delete_outline,
    );
    if (!confirm || !mounted) return;
    setState(() {
      _presets.removeAt(_selectedPresetIndex);
      _presetsDirty = true;
      _loadPresetAt(_selectedPresetIndex.clamp(0, _presets.length - 1));
    });
  }

  void _onPresetMenuAction(_PresetMenuAction action) {
    switch (action) {
      case _PresetMenuAction.add:
        _onAddEmptyPreset();
      case _PresetMenuAction.rename:
        _onRenamePreset();
      case _PresetMenuAction.delete:
        _onDeletePreset();
      case _PresetMenuAction.switchPreset:
        _onSwitchPreset();
    }
  }

  Widget _buildMediaTab() {
    return Column(
      children: [
        _buildCoverMediaPoolEditor(),
        Expanded(
            child: ViewEventMediaTab(
                eventContext: widget.eventContext,
                currentUID: _appContext.currentUser.id)),
      ],
    );
  }

  Widget _buildHeaderTab() {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      children: [
        AddEventHeadMeta(
          tecTitle: _tecTitle,
          tecSubtitle: _tecSubtitle,
          onRequiredFieldChange: (_) => setState(() {}),
          eventContext: widget.eventContext,
          showNotificationControls: false,
          allowSelfAsContributor: true,
          scrollable: false,
          expectedPresetBar: _buildExpectedAttendancePresetBar(),
          onExpectedAttendeesChanged: () {
            _flushSelectedExpectedPreset();
            setState(() => _expectedPresetsDirty = true);
          },
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
          child: _buildTemplateSetup(),
        ),
      ],
    );
  }

  Widget _buildTemplateSetup() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        leading: Icon(Icons.tune, color: colorScheme.onSurfaceVariant),
        title: Text(
          l10n.templateSetupTitle,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          l10n.templateSetupSubtitle,
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          _buildCategoryCard(),
          const Divider(height: 32),
          _buildTemplateNotifyDefaultCard(),
          const Divider(height: 32),
          _buildSubtitleListEditor(),
          const Divider(height: 32),
          _buildDayOfWeekPicker(),
        ],
      ),
    );
  }

  ExpectedAttendancePreset get _currentExpectedPreset =>
      _expectedPresets[_selectedExpectedPresetIndex];

  Widget _buildExpectedAttendancePresetBar() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: ListTile(
        leading: Icon(Icons.groups_outlined, color: colorScheme.primary),
        title: Text(
          _currentExpectedPreset.name,
          style:
              theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
            expectedAttendancePresetSubtitle(l10n, _currentExpectedPreset)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.templateExpectedDuplicate,
              icon: const Icon(Icons.copy_outlined),
              onPressed: _onDuplicateExpectedPreset,
            ),
            PopupMenuButton<_ExpectedPresetMenuAction>(
              tooltip: l10n.templateExpectedActions,
              onSelected: _onExpectedPresetMenuAction,
              itemBuilder: (context) => [
                PopupMenuItem(
                  value: _ExpectedPresetMenuAction.add,
                  child: Text(l10n.templatePresetAddEmpty),
                ),
                PopupMenuItem(
                  value: _ExpectedPresetMenuAction.rename,
                  child: Text(l10n.templateEditorRename),
                ),
                if (_expectedPresets.length > 1)
                  PopupMenuItem(
                    value: _ExpectedPresetMenuAction.delete,
                    child: Text(l10n.templateEditorDelete),
                  ),
                if (_expectedPresets.length > 1)
                  PopupMenuItem(
                    value: _ExpectedPresetMenuAction.switchPreset,
                    child: Text(l10n.templatePresetSwitch),
                  ),
              ],
            ),
          ],
        ),
        onTap: _expectedPresets.length > 1
            ? _onSwitchExpectedPreset
            : _onRenameExpectedPreset,
      ),
    );
  }

  void _flushSelectedExpectedPreset() {
    _expectedPresets[_selectedExpectedPresetIndex] =
        PostTemplateMapper.captureExpectedAsPreset(
      existing: _currentExpectedPreset,
      eventContext: widget.eventContext,
    );
  }

  void _loadExpectedPresetAt(int index) {
    _selectedExpectedPresetIndex = index;
    PostTemplateMapper.loadExpectedAttendancePresetForEditing(
      widget.eventContext,
      _expectedPresets[index],
    );
  }

  Future<void> _onSwitchExpectedPreset() async {
    _flushSelectedExpectedPreset();
    final l10n = AppLocalizations.of(context)!;
    final selected = await showExpectedAttendancePresetPicker(
      context: context,
      presets: _expectedPresets,
      selectedId: _currentExpectedPreset.id,
      title: l10n.expectedPresetPickerTitle,
      subtitle: l10n.expectedPresetPickerEditSubtitle,
    );
    if (!mounted || selected == null) return;
    final index = _expectedPresets.indexWhere((p) => p.id == selected.id);
    if (index < 0 || index == _selectedExpectedPresetIndex) return;
    setState(() => _loadExpectedPresetAt(index));
  }

  Future<void> _onDuplicateExpectedPreset() async {
    _flushSelectedExpectedPreset();
    final copy = _currentExpectedPreset.copy(
      id: ExpectedAttendancePreset.newId(),
      name: AppLocalizations.of(context)!
          .templatesCopyOf(_currentExpectedPreset.name),
    );
    setState(() {
      _expectedPresets.insert(_selectedExpectedPresetIndex + 1, copy);
      _expectedPresetsDirty = true;
      _loadExpectedPresetAt(_selectedExpectedPresetIndex + 1);
    });
  }

  Future<void> _onAddEmptyExpectedPreset() async {
    _flushSelectedExpectedPreset();
    final preset = ExpectedAttendancePreset(
      id: ExpectedAttendancePreset.newId(),
      name: AppLocalizations.of(context)!
          .templateExpectedDefaultName(_expectedPresets.length + 1),
    );
    setState(() {
      _expectedPresets.add(preset);
      _expectedPresetsDirty = true;
      _loadExpectedPresetAt(_expectedPresets.length - 1);
    });
  }

  Future<void> _onRenameExpectedPreset() async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _SchedulePresetNameDialog(
        title: AppLocalizations.of(context)!.templateExpectedRenameTitle,
        initialName: _currentExpectedPreset.name,
      ),
    );
    if (!mounted || name == null || name.trim().isEmpty) return;
    setState(() {
      _currentExpectedPreset.setName(name.trim());
      _expectedPresetsDirty = true;
    });
  }

  Future<void> _onDeleteExpectedPreset() async {
    if (_expectedPresets.length < 2) return;
    final l10n = AppLocalizations.of(context)!;
    final confirm = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.templateExpectedDeleteTitle,
      content: l10n.templateExpectedDeleteBody(_currentExpectedPreset.name),
      confirmText: l10n.templateEditorDelete,
      icon: Icons.delete_outline,
    );
    if (!confirm || !mounted) return;
    setState(() {
      _expectedPresets.removeAt(_selectedExpectedPresetIndex);
      _expectedPresetsDirty = true;
      _loadExpectedPresetAt(
          _selectedExpectedPresetIndex.clamp(0, _expectedPresets.length - 1));
    });
  }

  void _onExpectedPresetMenuAction(_ExpectedPresetMenuAction action) {
    switch (action) {
      case _ExpectedPresetMenuAction.add:
        _onAddEmptyExpectedPreset();
        break;
      case _ExpectedPresetMenuAction.rename:
        _onRenameExpectedPreset();
        break;
      case _ExpectedPresetMenuAction.delete:
        _onDeleteExpectedPreset();
        break;
      case _ExpectedPresetMenuAction.switchPreset:
        _onSwitchExpectedPreset();
        break;
    }
  }

  Widget _buildCategoryCard() {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.category_outlined, size: 20),
            const SizedBox(width: 8),
            Text(
              l10n.templateSetupCategory,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.templateSetupCategoryHelper,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: SegmentedButton<PostTemplateCategory>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment<PostTemplateCategory>(
                value: PostTemplateCategory.service,
                label: Text(localizedTemplateCategoryLabel(
                    l10n, PostTemplateCategory.service)),
                icon: const Icon(Icons.event_outlined),
              ),
              ButtonSegment<PostTemplateCategory>(
                value: PostTemplateCategory.cellGroup,
                label: Text(localizedTemplateCategoryLabel(
                    l10n, PostTemplateCategory.cellGroup)),
                icon: const Icon(Icons.groups_outlined),
              ),
            ],
            selected: {_category},
            onSelectionChanged: (selected) {
              if (selected.isEmpty) return;
              setState(() => _category = selected.first);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildTemplateNotifyDefaultCard() {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context)!;
    final location = widget.eventContext.head.location;
    final umbrellaLabel = NotificationTopics.locationUmbrellaLabel(location);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.notifications_outlined, size: 20),
            const SizedBox(width: 8),
            Text(
              l10n.templateSetupBroadcast,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.templateSetupBroadcastHelper,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(umbrellaLabel),
          subtitle: Text(
            _defaultNotifyLocation
                ? l10n.templateSetupBroadcastOn(umbrellaLabel)
                : l10n.templateSetupBroadcastOff,
          ),
          value: _defaultNotifyLocation,
          onChanged: (value) {
            if (value == null) return;
            setState(() => _defaultNotifyLocation = value);
          },
        ),
      ],
    );
  }

  Widget _buildDayOfWeekPicker() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.calendar_today_outlined, size: 20),
            const SizedBox(width: 8),
            Text(
              l10n.templateSetupDays,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.templateSetupDaysHelper,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: List.generate(7, (i) {
            final day = i + 1;
            final selected = _defaultDaysOfWeek.contains(day);
            return FilterChip(
              label: Text(weekdayShortLabel(l10n, day)),
              selected: selected,
              onSelected: (_) => setState(() {
                _defaultDaysOfWeek = PostTemplate.normalizeDaysOfWeek(
                  selected
                      ? _defaultDaysOfWeek.where((d) => d != day).toList()
                      : [..._defaultDaysOfWeek, day],
                );
              }),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildSubtitleListEditor() {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.format_list_bulleted, size: 20),
            const SizedBox(width: 8),
            Text(
              l10n.templateSetupSubtitles,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          l10n.templateSetupSubtitlesHelper,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
        const SizedBox(height: 16),
        if (_subtitles.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            child: Center(
              child: Text(
                l10n.templateSetupSubtitlesEmpty,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          )
        else
          ..._subtitles.asMap().entries.map((entry) {
            final index = entry.key;
            final subtitle = entry.value;
            return _buildSubtitleItem(index, subtitle);
          }),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _onAddSubtitle,
          icon: const Icon(Icons.add, size: 18),
          label: Text(l10n.templateSetupAddSubtitle),
        ),
      ],
    );
  }

  Widget _buildSubtitleItem(int index, String subtitle) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(12),
        child: ListTile(
          title: Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit, size: 20),
                onPressed: () => _onEditSubtitle(index, subtitle),
                tooltip: AppLocalizations.of(context)!.templateEditorEdit,
              ),
              IconButton(
                icon: const Icon(Icons.delete, size: 20),
                color: colorScheme.error,
                onPressed: () => _onRemoveSubtitle(index),
                tooltip: AppLocalizations.of(context)!.templateEditorDelete,
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _onAddSubtitle() {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AppDialog(
        icon: Icons.subtitles_outlined,
        title: l10n.templateSubtitleAddTitle,
        child: TextField(
          controller: controller,
          decoration: AppDialog.inputDecoration(
            label: l10n.templateSubtitleFieldLabel,
            hint: l10n.templateSubtitleFieldHint,
            maxLines: 2,
          ),
          maxLines: 2,
          maxLength: 128,
          autofocus: true,
        ),
        actions: AppDialogActions(
          onCancel: () => Navigator.of(context).pop(),
          onConfirm: () {
            final text = controller.text.trim();
            if (text.isNotEmpty) {
              setState(() {
                _subtitles.add(text);
              });
              Navigator.of(context).pop();
            }
          },
          confirmLabel: l10n.templateSubtitleAddAction,
        ),
      ),
    );
  }

  void _onEditSubtitle(int index, String currentSubtitle) {
    final controller = TextEditingController(text: currentSubtitle);
    final l10n = AppLocalizations.of(context)!;
    showDialog(
      context: context,
      builder: (context) => AppDialog(
        icon: Icons.edit_outlined,
        title: l10n.templateSubtitleEditTitle,
        child: TextField(
          controller: controller,
          decoration: AppDialog.inputDecoration(
            label: l10n.templateSubtitleFieldLabel,
            hint: l10n.templateSubtitleFieldHint,
            maxLines: 2,
          ),
          maxLines: 2,
          maxLength: 128,
          autofocus: true,
        ),
        actions: AppDialogActions(
          onCancel: () => Navigator.of(context).pop(),
          onConfirm: () {
            final text = controller.text.trim();
            if (text.isNotEmpty) {
              setState(() {
                _subtitles[index] = text;
              });
              Navigator.of(context).pop();
            }
          },
          confirmLabel: l10n.save,
        ),
      ),
    );
  }

  void _onRemoveSubtitle(int index) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.templateSubtitleDeleteTitle,
      content: l10n.templateSubtitleDeleteBody(_subtitles[index]),
      confirmText: l10n.templateEditorDelete,
      icon: Icons.delete_outline,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _subtitles.removeAt(index);
    });
  }

  // * Cover Image Pool (stored as BodyMediaPool)

  Widget _buildCoverMediaPoolEditor() {
    final l10n = AppLocalizations.of(context)!;
    return Card(
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.image_outlined, size: 20),
                const SizedBox(width: 8),
                Text(
                  l10n.templateCoverPoolTitle,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.templateCoverPoolHelper,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            if (_bodyMediaPool.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16.0),
                child: Center(
                  child: Text(
                    l10n.templateCoverPoolEmpty,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ),
              )
            else
              ..._bodyMediaPool
                  .asMap()
                  .entries
                  .map((entry) => _buildPoolMediaItem(
                        entry.value,
                        onDelete: () =>
                            setState(() => _bodyMediaPool.removeAt(entry.key)),
                      )),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: _onAddCoverPoolItem,
              icon: const Icon(Icons.add, size: 18),
              label: Text(l10n.templateCoverPoolAdd),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPoolMediaItem(Map<String, dynamic> item,
      {required VoidCallback onDelete}) {
    final l10n = AppLocalizations.of(context)!;
    final bool isVideo = item['type'] == 'vid';
    final String? thumbnailSrc = item['thumbnailSrc'];
    final String src = item['src'] ?? '';
    final String? title =
        item['title']?.isNotEmpty == true ? item['title'] : null;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: SizedBox(
            width: 56,
            height: 56,
            child: _buildPoolItemThumbnail(
                isVideo: isVideo, thumbnailSrc: thumbnailSrc, src: src),
          ),
        ),
        title: Text(
          title ??
              (isVideo
                  ? l10n.templateCoverPoolVideo
                  : l10n.templateCoverPoolImage),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          src,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete, size: 20),
          color: Theme.of(context).colorScheme.error,
          onPressed: onDelete,
          tooltip: l10n.templateCoverPoolRemove,
        ),
      ),
    );
  }

  Widget _buildPoolItemThumbnail(
      {required bool isVideo, String? thumbnailSrc, required String src}) {
    final displaySrc = isVideo ? thumbnailSrc : src;
    if (displaySrc != null && displaySrc.isNotEmpty) {
      return Image.network(
        NetworkImageHelper.getImageUrl(displaySrc),
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _poolItemFallbackIcon(isVideo),
      );
    }
    return _poolItemFallbackIcon(isVideo);
  }

  Widget _poolItemFallbackIcon(bool isVideo) {
    return Container(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      child: Icon(
        isVideo ? Icons.videocam_outlined : Icons.image_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }

  Future<void> _onAddCoverPoolItem() async {
    final result = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => AddMediaFilePage(
          eventContext: widget.eventContext,
          returnResultOnly: true,
        ),
      ),
    );
    if (!mounted || result == null) return;

    setState(() {
      _bodyMediaPool.add({
        'src': result['src'] ?? '',
        'type': result['type'] ?? 'img',
        'title': result['title'] ?? '',
        'thumbnailSrc': result['thumbnailSrc'] ?? '',
      });
    });
  }

  List<Widget> _buildHeaderSliver(final double webHorizontalPadding) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final hasKeyGraphic = _previewKeyGraphicSrc() != null;

    return [
      SliverAppBar(
        expandedHeight:
            hasKeyGraphic ? MediaQuery.of(context).size.height * 0.33 : null,
        flexibleSpace: FlexibleSpaceBar(background: _buildAppBarBackground()),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
        title: Text(
          widget.oldTemplate.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            tooltip: l10n.templateEditorHistory,
            onPressed: _openChangeHistory,
            icon: const Icon(Icons.history),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FilledButton.tonalIcon(
              onPressed: _onSavePostTemplateClick,
              icon: const Icon(Icons.save, size: 18),
              label: Text(l10n.templateEditorSave),
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.tertiaryContainer,
                foregroundColor: colorScheme.onTertiaryContainer,
              ),
            ),
          ),
          FilledButton.tonalIcon(
            onPressed: _showSettings,
            icon: const Icon(Icons.edit, size: 18),
            label: Text(l10n.templateEditorEdit),
            style: FilledButton.styleFrom(
              backgroundColor:
                  colorScheme.primaryContainer.withValues(alpha: 0.8),
              foregroundColor: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      SliverPadding(
        padding:
            EdgeInsets.symmetric(horizontal: webHorizontalPadding, vertical: 8),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            TabBar(
              labelColor: colorScheme.primary,
              unselectedLabelColor: colorScheme.onSurfaceVariant,
              indicatorColor: colorScheme.primary,
              indicatorWeight: 3,
              controller: _tabController,
              tabs: [
                Tab(
                    icon: const Icon(Icons.info_outline),
                    text: l10n.postDraftTabHeader),
                Tab(
                    icon: const Icon(Icons.article_outlined),
                    text: l10n.templateEditorTabAbout),
                Tab(
                    icon: const Icon(Icons.calendar_today),
                    text: l10n.postDraftTabSchedule),
                Tab(
                    icon: const Icon(Icons.photo_album),
                    text: l10n.postDraftTabMedia),
              ],
            ),
          ]),
        ),
      ),
    ];
  }

  /// Template AppBar preview: fixed head media → cover pool → first speaker.
  String? _previewKeyGraphicSrc() {
    final fromHead = _firstImageSrc(widget.eventContext.head.media);
    if (fromHead != null) return fromHead;

    final coverPool =
        _bodyMediaPool.isNotEmpty ? _bodyMediaPool : _headMediaPool;
    final fromPool = _firstImageSrc(coverPool);
    if (fromPool != null) return fromPool;

    final speaker = widget.eventContext.head.leadSpeakerImgSrc;
    if (speaker != null && speaker.isNotEmpty) return speaker;
    return null;
  }

  String? _firstImageSrc(List<Map<String, dynamic>> items) {
    for (final entry in items) {
      if (entry['type'] == 'img') {
        final src = entry['src'] as String?;
        if (src != null && src.isNotEmpty) return src;
      }
    }
    return null;
  }

  Widget? _buildAppBarBackground() {
    final keyGraphic = _previewKeyGraphicSrc();
    if (keyGraphic == null) return null;
    return Image.network(
      NetworkImageHelper.getImageUrl(keyGraphic),
      fit: BoxFit.cover,
    );
  }

  void _showSettings() {
    showModalBottomSheet(
      showDragHandle: true,
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28), topRight: Radius.circular(28)),
      ),
      builder: (_) => TemplateEditSheet(
        onEditAbout: _onEditBodyClick,
        onAddSchedule: _onAddScheduleItem,
        onArrangeSchedule: _onArrangeSchedule,
        onEditMedia: _onEditMediaTap,
        canArrange: widget.eventContext.program.roles.isNotEmpty,
      ),
    );
  }

  void _onEditBodyClick() {
    Navigator.of(context).pop();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                EditBodyPage(eventContext: widget.eventContext))).then((_) {
      setState(() {});
      _tabController.animateTo(_aboutTabIndex);
    });
  }

  void _onAddScheduleItem() async {
    Navigator.of(context).pop();
    Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    AddEventProgramPage(eventContext: widget.eventContext)))
        .then((_) async {
      widget.eventContext.program.orderProgramsByStartTime();
      setState(() {});
      _tabController.animateTo(_scheduleTabIndex);
    });
  }

  void _onArrangeSchedule() {
    Navigator.of(context).pop();
    Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ArrangeSchedulePage(eventContext: widget.eventContext),
      ),
    ).then((_) {
      if (!mounted) return;
      setState(() {});
      _tabController.animateTo(_scheduleTabIndex);
    });
  }

  void _onEditMediaTap() {
    Navigator.of(context).pop();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                EditGalleryPage(eventContext: widget.eventContext))).then((_) {
      setState(() {});
      _tabController.animateTo(_mediaTabIndex);
    });
  }

  void _updateBody() {
    setState(() {});
  }

  void _openChangeHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ViewTemplateLogsPage(template: widget.oldTemplate)),
    );
  }

  void _onSavePostTemplateClick() async {
    final String? logMessage = await showDialog<String>(
      context: context,
      builder: (_) => const TemplateLogDialog(),
    );
    if (logMessage == null || !mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final saved = await DialogManager.runWithSteppedProgressDialog(
      context: context,
      title: l10n.templateSavingTitle,
      initialMessage: l10n.templateSavingPreparing,
      errorTitle: l10n.templateSaveFailed,
      action: (onProgress) =>
          _performTemplateSave(onProgress, logMessage: logMessage),
    );
    if (!mounted || !saved) return;
    _isSaved = true;
    _popRouteAfterAllowing();
  }

  Future<void> _performTemplateSave(
    LoadProgressReporter onProgress, {
    required String logMessage,
  }) async {
    const total = 3;
    final l10n = AppLocalizations.of(context)!;
    onProgress(
        completed: 0, total: total, message: l10n.templateSavingPreparing);
    debugPrint('---- begin converting to post template');
    _flushSelectedPreset();
    _flushSelectedExpectedPreset();
    final first = _presets.first;
    final startTime = first.startTime?.millisecondsSinceEpoch;
    final finishTime = first.finishTime?.millisecondsSinceEpoch;
    final firstExpected = _expectedPresets.first;

    final Map<String, dynamic> templateData = {
      'Title': _tecTitle.text.trim(),
      'Description': widget.oldTemplate.description,
      'HeadTitle': _tecTitle.text.trim(),
      'Body': widget.eventContext.encodedBody,
      'Location': widget.eventContext.head.location,
      'Category': _category.firestoreValue,
      'Topics': _defaultNotifyLocation
          ? [
              NotificationTopics.locationUmbrella(
                  widget.eventContext.head.location),
            ]
          : <String>[],
      'TagIDs': widget.eventContext.head.tagIDs,
      'CellGroupIDs': widget.eventContext.head.cellGroupIDs,
      'ExpectedAttendeeUserIDs': List<String>.from(firstExpected.userIds),
      'ExpectedAttendancePresets':
          _expectedPresets.map((p) => p.toJson()).toList(),
      'Contributors': widget.eventContext.metadata.contributorUIDs,
      'LeadSpeakerUID': widget.eventContext.metadata.leadSpeakerUID,
      'LeadSpeakerUIDs': widget.eventContext.metadata.leadSpeakerUIDs,
      'IsPeriodParent': widget.eventContext.metadata.isPeriodParent,
      'Subtitles': _subtitles,
      'AllDay': widget.eventContext.program.allDay,
      'Online': widget.eventContext.program.online,
      'Address': widget.eventContext.program.address,
      'MapLink': widget.eventContext.program.mapLink,
      'StartTime': startTime,
      'FinishTime': finishTime,
      'Media': widget.eventContext.media.allMedia,
      'HeadMedia': widget.eventContext.head.media,
      'HeadMediaPool': _headMediaPool,
      'BodyMediaPool': _bodyMediaPool,
      'Roles': SchedulePreset.rolesToJson(true, first.roles),
      'SchedulePresets': _presets.map((p) => p.toJson(true)).toList(),
      'DefaultDaysOfWeek': _defaultDaysOfWeek,
      'DefaultDayOfWeek':
          _defaultDaysOfWeek.isEmpty ? null : _defaultDaysOfWeek.first,
      'Logs': widget.oldTemplate.toJson(true)['Logs'],
    };
    final PostTemplate updatedTemplate =
        PostTemplate.fromMap(true, widget.eventContext.id, templateData);
    updatedTemplate.addLog(
      log: logMessage,
      uid: _appContext.currentUser.id,
      ts: DateTime.now(),
    );

    // Save to DB
    onProgress(completed: 1, total: total, message: l10n.templateSavingCloud);
    debugPrint('---- begin saving template ID (${updatedTemplate.id}) to DB');
    final PostTemplateDBManager postTemplateDBManager = PostTemplateDBManager();
    final int lastUpdate =
        await postTemplateDBManager.updateTemplate(updatedTemplate);
    await UserActivityRecorder().record(
      actorUserId: _appContext.currentUser.id,
      log: UserActivityMessages.editedPostTemplate,
      documentId: updatedTemplate.id,
      title: updatedTemplate.title,
    );

    // Upsert locally — do not clear the whole box (would wipe other templates).
    onProgress(completed: 2, total: total, message: l10n.templateSavingLocal);
    debugPrint('---- begin saving locally');
    final LocalDataManager localDataManager = LocalDataManager();
    await localDataManager.writePostTemplateData(updatedTemplate);
    await localDataManager.writeLastPostTemplateUpdate(lastUpdate);
    debugPrint('---- FINISHED UPDATING POST TEMPLATE');
  }
}

enum _PresetMenuAction { add, rename, delete, switchPreset }

enum _ExpectedPresetMenuAction { add, rename, delete, switchPreset }

class _SchedulePresetNameDialog extends StatefulWidget {
  const _SchedulePresetNameDialog({
    required this.title,
    required this.initialName,
  });

  final String title;
  final String initialName;

  @override
  State<_SchedulePresetNameDialog> createState() =>
      _SchedulePresetNameDialogState();
}

class _SchedulePresetNameDialogState extends State<_SchedulePresetNameDialog> {
  late final TextEditingController _controller;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    Navigator.of(context).pop(_controller.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return AppDialog(
      icon: Icons.drive_file_rename_outline,
      title: widget.title,
      child: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: AppDialog.inputDecoration(
            label: l10n.templatePresetNameLabel,
            hint: l10n.templatePresetNameHint,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return l10n.templatePresetNameRequired;
            }
            return null;
          },
          onFieldSubmitted: (_) => _submit(),
        ),
      ),
      actions: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: _submit,
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }
}
