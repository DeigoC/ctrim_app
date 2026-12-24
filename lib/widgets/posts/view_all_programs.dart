import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../models/user.dart';
import '../../pages/events/arrange_schedule_page.dart';
import '../../pages/events/edit_event_date_location_page.dart';
import '../../pages/events/edit_program_role_page.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/event_context.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/schedule_assignee_suggestions.dart';
import '../../utility/schedule_timeline_layout.dart';
import '../common/action_sheet.dart';
import 'schedule_coverage_band.dart';
import 'schedule_role_detail_sheet.dart';
import 'schedule_timeline.dart';

class ViewAllPrograms extends StatefulWidget {
  const ViewAllPrograms({
    super.key,
    required this.eventContext,
    required this.onProgramChanged,
    this.isAddingPost = false,
    this.timeOnlySchedule = false,
  });
  final EventContext eventContext;
  final Function onProgramChanged;
  final bool isAddingPost;

  /// Post templates: show typical time only; calendar date is set when creating posts.
  final bool timeOnlySchedule;

  @override
  State<ViewAllPrograms> createState() => _ViewAllProgramsPageState();
}

class _ViewAllProgramsPageState extends State<ViewAllPrograms>
    with SingleTickerProviderStateMixin {
  static final DateFormat _startFormat = DateFormat('EEEE d MMM yyyy');
  static final DateFormat _startFormatAllDay = DateFormat('EEEE d MMM yyyy');
  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static const double _detailPaneWidth = 320;
  static const Duration _detailPaneDuration = Duration(milliseconds: 360);
  late final AppContext _appContext;

  /// Role shown in the wide-screen detail pane; phones use a modal sheet.
  int? _selectedRoleId;

  /// Stays set while the pane animates shut, so the card can fade instead of
  /// popping out on the frame selection clears.
  int? _detailPaneRoleId;
  late final AnimationController _detailPaneController;
  late final CurvedAnimation _detailPaneSize;
  late final CurvedAnimation _detailPaneFade;

  @override
  void initState() {
    _appContext = Provider.of<AppContext>(context, listen: false);
    super.initState();
    _detailPaneController = AnimationController(
      vsync: this,
      duration: _detailPaneDuration,
    );
    _detailPaneSize = CurvedAnimation(
      parent: _detailPaneController,
      curve: Curves.easeInOutCubic,
    );
    _detailPaneFade = CurvedAnimation(
      parent: _detailPaneController,
      curve: const Interval(0, 0.72, curve: Curves.easeOut),
      reverseCurve: const Interval(0.2, 1, curve: Curves.easeIn),
    );
    _detailPaneController.addStatusListener(_onDetailPaneStatus);
  }

  @override
  void dispose() {
    _detailPaneController.removeStatusListener(_onDetailPaneStatus);
    _detailPaneFade.dispose();
    _detailPaneSize.dispose();
    _detailPaneController.dispose();
    super.dispose();
  }

  void _onDetailPaneStatus(AnimationStatus status) {
    if (!mounted || status != AnimationStatus.dismissed) return;
    if (_selectedRoleId != null || _detailPaneRoleId == null) return;
    setState(() => _detailPaneRoleId = null);
  }

  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => c.usersEpoch);
    widget.eventContext.program.orderProgramsByStartTime();
    widget.eventContext.program.ensureUniqueRoleIds();
    if (widget.eventContext.head.eventDate != null) {
      return _buildBodyWithEventDate();
    }
    return SingleChildScrollView(child: _buildEventDateSelector());
  }

  Widget _buildBodyWithEventDate() {
    final List<Map<String, dynamic>> programRoles = _visibleRoles();
    final isWide = ResponsiveLayout.isWideScreenOf(context);
    final layout = ScheduleTimelineLayout.build(
      roles: programRoles,
      laneCap: isWide
          ? ScheduleTimelineLayout.wideLaneCap
          : ScheduleTimelineLayout.phoneLaneCap,
      finishTime: widget.eventContext.program.finishTime,
    );

    return SafeArea(
      top: false,
      child: Column(children: [
        Expanded(
            child: CustomScrollView(slivers: [
          SliverToBoxAdapter(child: _buildEventDateSelector()),
          SliverToBoxAdapter(child: _buildScheduleBody(layout, isWide)),
          const SliverToBoxAdapter(child: SizedBox(height: 88)),
        ]))
      ]),
    );
  }

  List<Map<String, dynamic>> _visibleRoles() {
    return List<Map<String, dynamic>>.from(_appContext.isCurrentUserGuest
        ? widget.eventContext.program.roles.where((e) => e['for_guests'])
        : widget.eventContext.program.roles);
  }

  Widget _buildScheduleBody(
      final ScheduleTimelineLayout layout, final bool isWide) {
    if (layout.isEmpty &&
        layout.coverageRoles.isEmpty &&
        layout.untimedRoles.isEmpty) {
      return _buildEmptySchedule();
    }

    final timeline = Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      child: ScheduleTimeline(
        key: ValueKey(widget.eventContext.program.scheduleLayoutSignature),
        layout: layout,
        selectedRoleId: isWide ? _selectedRoleId : null,
        usersForRole: _usersForRole,
        onRoleTap: (role) => _onRoleTap(role, isWide),
        onRoleLongPress: _canEditPostProgram() ? _onRoleLongPress : null,
        onOverflowTap: _showOverflowRoles,
        onEmptyTap: _canEditPostProgram() ? _onAddScheduleAt : null,
      ),
    );

    // Wide screens keep the timeline in the row even while the pane is shut,
    // so opening it eases the canvas narrower instead of snapping the width.
    final Widget body = isWide
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: timeline),
              _buildDetailPaneSlot(),
            ],
          )
        : timeline;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_canEditPostProgram() && layout.placements.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: _openArrangeSchedulePage,
                icon: const Icon(Icons.swap_vert, size: 18),
                label: Text(AppLocalizations.of(context)!.scheduleArrangeTitle),
              ),
            ),
          ),
        if (layout.coverageRoles.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
            child: ScheduleCoverageBand(
              coverageRoles: layout.coverageRoles,
              usersForRole: _usersForRole,
              onRoleTap: (role) => _onRoleTap(role, isWide),
              onRoleLongPress: _canEditPostProgram() ? _onRoleLongPress : null,
              selectedRoleId: isWide ? _selectedRoleId : null,
            ),
          ),
        body,
        if (layout.untimedRoles.isNotEmpty)
          _buildUntimedRoles(layout.untimedRoles),
      ],
    );
  }

  void _openArrangeSchedulePage() {
    Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ArrangeSchedulePage(eventContext: widget.eventContext),
      ),
    ).then((changed) {
      if (!mounted) return;
      setState(() {});
      if (changed == true) widget.onProgramChanged();
    });
  }

  /// Grows and fades the side pane from the trailing edge. The timeline is the
  /// other child of the row, so its width follows this slot.
  Widget _buildDetailPaneSlot() {
    final paneRole = _roleById(_detailPaneRoleId);
    return IgnorePointer(
      ignoring: _selectedRoleId == null,
      child: SizeTransition(
        axis: Axis.horizontal,
        axisAlignment: 1,
        sizeFactor: _detailPaneSize,
        child: FadeTransition(
          opacity: _detailPaneFade,
          child: SizedBox(
            width: paneRole == null ? 0 : _detailPaneWidth,
            child: paneRole == null
                ? const SizedBox.shrink()
                : _buildDetailPane(paneRole),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailPane(final Map<String, dynamic> role) {
    return Card(
      elevation: 0,
      margin: const EdgeInsets.fromLTRB(0, 8, 12, 16),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: ScheduleRoleDetailSheet(
            key: ValueKey<int>(role['id'] as int),
            role: role,
            assignedUsers: _usersForRole(role),
            canEdit: _canEditRole(role),
            suggestions: _suggestionsFor(role),
            onUseAssignees: _canEditRole(role)
                ? (suggestion) => _applySuggestion(role, suggestion)
                : null,
            onEdit: () => _openEditProgramPage(role),
            onClose: _clearWideSelection,
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySchedule() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 24, 32, 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.schedule,
              size: 56,
              color: colorScheme.primary.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            l10n.scheduleEmptyTitle,
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _canEditPostProgram()
                ? l10n.scheduleEmptyBodyEditor
                : l10n.scheduleEmptyBodyViewer,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  /// Roles missing a start or end cannot sit on the time axis.
  Widget _buildUntimedRoles(final List<Map<String, dynamic>> roles) {
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(indent: 16, endIndent: 16),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(
            AppLocalizations.of(context)!.scheduleUntimedSectionTitle,
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
        for (final role in roles)
          ListTile(
            leading: const Icon(Icons.help_outline),
            title: Text(role['title'] as String),
            onTap: () => _onRoleTap(role, false),
            onLongPress:
                _canEditPostProgram() ? () => _onRoleLongPress(role) : null,
          ),
      ],
    );
  }

  List<User> _usersForRole(final Map<String, dynamic> role) {
    return (role['uids'] as List<String>)
        .map((e) => _appContext.userById(e))
        .whereType<User>()
        .toList();
  }

  Map<String, dynamic>? _roleById(final int? roleId) {
    if (roleId == null) return null;
    for (final role in _visibleRoles()) {
      if (role['id'] == roleId) return _roleForEdit(role);
    }
    return null;
  }

  Map<String, dynamic> _roleForEdit(final Map<String, dynamic> role) {
    final roleId = role['id'] as int;
    return widget.eventContext.program.roles
        .firstWhere((entry) => entry['id'] == roleId);
  }

  bool _canEditRole(final Map<String, dynamic> role) {
    if (_canEditPostProgram()) return true;
    final start = role['start'] as DateTime?;
    if (start == null) return false;
    return (widget.eventContext.isUserAuthor(_appContext.currentUser.id) ||
            widget.eventContext
                .isUserContributor(_appContext.currentUser.id)) &&
        DateTime.now().isBefore(start);
  }

  Widget _buildEventDateSelector() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    String dateStr =
        widget.timeOnlySchedule ? 'No start time set' : 'No Date Selected';
    String timeStr = '';
    if (widget.eventContext.head.eventDate != null) {
      if (widget.timeOnlySchedule) {
        if (widget.eventContext.program.allDay) {
          dateStr = 'All day';
          timeStr = 'Calendar date is chosen when creating a post';
        } else {
          dateStr = 'Typical time';
          final finish = widget.eventContext.program.finishTime;
          timeStr = finish == null
              ? _timeFormat.format(widget.eventContext.head.eventDate!)
              : 'From ${_timeFormat.format(widget.eventContext.head.eventDate!)} to ${_timeFormat.format(finish)}';
        }
      } else if (widget.eventContext.program.allDay) {
        dateStr =
            "${_startFormatAllDay.format(widget.eventContext.head.eventDate!)} (All Day)";
      } else {
        dateStr = _startFormat.format(widget.eventContext.head.eventDate!);
        final finish = widget.eventContext.program.finishTime;
        final startLabel =
            _timeFormat.format(widget.eventContext.head.eventDate!);
        timeStr = finish == null
            ? startLabel
            : 'From $startLabel to ${_timeFormat.format(finish)}';
      }
    } else if (widget.timeOnlySchedule) {
      timeStr = 'Tap to set typical time & location';
    }

    final List<Widget> children = [
      Card(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Column(
          children: [
            ListTile(
                title: Text(dateStr,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                subtitle: timeStr.isNotEmpty ? Text(timeStr) : null,
                leading: Icon(
                  widget.timeOnlySchedule
                      ? Icons.schedule
                      : Icons.calendar_month,
                  color: colorScheme.primary,
                )),
            const Divider(height: 1, indent: 16, endIndent: 16),
            ListTile(
                title: Text(widget.eventContext.head.location,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  widget.eventContext.program.address,
                  maxLines: null,
                ),
                trailing: _buildLocationTrailingIcon(),
                leading: Icon(Icons.map, color: colorScheme.primary)),
          ],
        ),
      ),
      const SizedBox(height: 8),
    ];

    children.add(const SizedBox(height: 8));
    children.add(const Divider(thickness: 1));

    return InkWell(
        onTap: _canEditPostProgram() ? _onEditPostProgram : null,
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children));
  }

  void _clearWideSelection() {
    if (_selectedRoleId == null) return;
    setState(() => _selectedRoleId = null);
    _detailPaneController.reverse();
  }

  void _showWideSelection(final int roleId) {
    setState(() {
      _selectedRoleId = roleId;
      _detailPaneRoleId = roleId;
    });
    _detailPaneController.forward();
  }

  void _onRoleLongPress(final Map<String, dynamic> role) {
    if (!_canEditRole(role)) return;
    HapticFeedback.mediumImpact();
    _openEditProgramPage(role);
  }

  void _onRoleTap(final Map<String, dynamic> role, final bool isWide) {
    final int roleId = role['id'] as int;
    if (isWide) {
      if (_selectedRoleId == roleId) {
        _clearWideSelection();
      } else {
        _showWideSelection(roleId);
      }
      return;
    }

    showScheduleRoleDetailSheet(
      context: context,
      role: role,
      assignedUsers: _usersForRole(role),
      canEdit: _canEditRole(role),
      allRoles: widget.eventContext.program.roles,
      usersForRole: _usersForRole,
      onUseAssignees: _canEditRole(role)
          ? (suggestion) => _applySuggestion(role, suggestion)
          : null,
      onEdit: () {
        Navigator.of(context).pop();
        _openEditProgramPage(role);
      },
    );
  }

  void _showOverflowRoles(final ScheduleTimelineOverflow overflow) {
    final l10n = AppLocalizations.of(context)!;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      constraints: ResponsiveLayout.bottomSheetConstraintsOf(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28), topRight: Radius.circular(28)),
      ),
      builder: (sheetContext) => SafeArea(
        child: ActionSheetShell(
          icon: Icons.layers_outlined,
          title: l10n.scheduleParallelSheetTitle,
          subtitle: l10n.scheduleParallelSheetSubtitle,
          children: [
            for (final role in overflow.roles)
              ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(role['title'] as String),
                subtitle: Text(_roleTimeRange(role)),
                onTap: () {
                  Navigator.of(sheetContext).pop();
                  _onRoleTap(role, false);
                },
                onLongPress: _canEditPostProgram()
                    ? () {
                        Navigator.of(sheetContext).pop();
                        _onRoleLongPress(role);
                      }
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  String _roleTimeRange(final Map<String, dynamic> role) {
    final start = role['start'] as DateTime?;
    final end = role['end'] as DateTime?;
    if (start == null || end == null) {
      return AppLocalizations.of(context)!.scheduleNoTimeSet;
    }
    return '${_timeFormat.format(start)} - ${_timeFormat.format(end)}';
  }

  Widget? _buildLocationTrailingIcon() {
    if (!widget.eventContext.program.hasLocationLaunchUrl) {
      return null;
    }
    if (widget.eventContext.program.online) {
      return FilledButton.tonal(
        onPressed: _onClickLocationTrailingIcon,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.videocam, size: 16),
            SizedBox(width: 4),
            Text('Join'),
          ],
        ),
      );
    }
    return FilledButton.tonal(
      onPressed: _onClickLocationTrailingIcon,
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.map, size: 16),
          SizedBox(width: 4),
          Text('Maps'),
        ],
      ),
    );
  }

  // * LOGIC
  bool _canEditPostProgram() {
    if (widget.isAddingPost ||
        widget.eventContext.isUserAuthor(_appContext.currentUser.id) ||
        widget.eventContext.isUserContributor(_appContext.currentUser.id)) {
      return true;
    }
    return DateTime.now().isBefore(widget.eventContext.head.eventDate ??
            DateTime.now().subtract(const Duration(days: 1))) &&
        (widget.eventContext.isUserAuthor(_appContext.currentUser.id) ||
            widget.eventContext.isUserContributor(_appContext.currentUser.id));
  }

  void _onAddScheduleAt(final DateTime start) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AddEventProgramPage(
          eventContext: widget.eventContext,
          initialStart: start,
        ),
      ),
    ).then((_) {
      if (!mounted) return;
      setState(() {});
      widget.onProgramChanged();
    });
  }

  List<ScheduleAssigneeSuggestion> _suggestionsFor(
    final Map<String, dynamic> role,
  ) {
    if (!_canEditRole(role)) return const [];
    return ScheduleAssigneeSuggestions.forRole(
      role: role,
      roles: widget.eventContext.program.roles,
    );
  }

  void _applySuggestion(
    final Map<String, dynamic> role,
    final ScheduleAssigneeSuggestion suggestion,
  ) {
    final current = List<String>.from(role['uids'] as List? ?? const []);
    final next = ScheduleAssigneeSuggestions.unionAssignees(
      current: current,
      adding: suggestion.uids,
    );
    final added = next.where((id) => !current.contains(id)).toList();
    final roleId = role['id'] as int;
    widget.eventContext.program.replaceRoleAssignees(
      roleId: roleId,
      uids: next,
    );
    if (added.isNotEmpty) {
      widget.eventContext.addRoleAdditionNotification(added, roleId);
    }
    widget.eventContext.allowSavingOfTheEdit();
    setState(() {});
    widget.onProgramChanged();
  }

  void _openEditProgramPage(final Map<String, dynamic> programEntry) {
    final role = _roleForEdit(programEntry);
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => EditEventProgramPage(
                  eventContext: widget.eventContext,
                  programEntry: role,
                ))).then((_) {
      if (!mounted) return;
      setState(() {});
      widget.onProgramChanged();
    });
  }

  void _onClickLocationTrailingIcon() {
    final String link = widget.eventContext.program.locationLaunchUrl.trim();
    if (link.isEmpty) return;
    launchUrlString(link, mode: LaunchMode.externalApplication)
        .onError((error, stackTrace) async {
      debugPrint('error with link: $link');
      if (!mounted) return false;
      DialogManager.showAlertDialog(
          context: context,
          title: 'Error!',
          content:
              'Attempted to open the following link:\n\n$link. \n\nError message: $error');
      return false; // ???
    }).then((success) {
      if (!success && mounted) {
        DialogManager.showAlertDialog(
            context: context,
            title: 'Error!',
            content: 'Attempted to open the following link:\n\n$link');
      }
    });
  }

  void _onEditPostProgram() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditEventDateLocationPage(
          eventContext: widget.eventContext,
          timeOnly: widget.timeOnlySchedule,
        ),
      ),
    ).then((_) {
      widget.eventContext.program.orderProgramsByStartTime();
      if (!mounted) return;
      setState(() {});
      widget.onProgramChanged();
    });
  }
}
