import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/devotional_db_manager.dart';
import '../../firebase/db_managers/user_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/cell_group.dart';
import '../../models/event/event_head.dart';
import '../../models/user.dart';
import '../../models/user_activity_record.dart';
import '../../models/user_role_assignment.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/gallery_viewer.dart';
import '../../utility/placeholder_user_permissions.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/user_schedule_service.dart';
import '../../utility/catalog/user_tag_helpers.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/cell_group_roster_helpers.dart';
import '../../utility/app_links.dart';
import '../../utility/user_activity_lookups.dart';
import '../../utility/user_activity_subjects.dart';
import '../../utility/devotional_access.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/devotional_progress_summary.dart';
import '../../utility/user_cell_group_attendance.dart';
import '../../utility/volunteer_role_helpers.dart';
import '../../widgets/common/load_error_inline.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/my_avatar_stack.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/catalog/user_tag_chip.dart';
import '../../widgets/personal/devotional_progress_banner.dart';
import '../../widgets/personal/user_activity_tile.dart';
import '../../widgets/personal/user_contributor_posts_preview.dart';
import '../../widgets/volunteer_role_badge.dart';
import '../view_gallery_page.dart';
import 'devotional_notes_page.dart';
import 'edit_user_page.dart';
import 'view_user_activity_page.dart';
import 'view_user_roles_page.dart';

class ViewUserProfilePage extends StatefulWidget {
  const ViewUserProfilePage({
    super.key,
    required this.selectedUser,
    this.showPostsLink = true,
  });

  final User selectedUser;
  final bool showPostsLink;

  @override
  State<ViewUserProfilePage> createState() => _ViewUserProfilePageState();
}

class _ViewUserProfilePageState extends State<ViewUserProfilePage> {
  late final AppContext _appContext;
  late User _user;
  final UserScheduleService _scheduleService = UserScheduleService();
  final UserDBManager _userDBManager = UserDBManager();
  static final DateFormat _eventDateFormat = DateFormat('EEE d MMM');
  static final DateFormat _timeFormat = DateFormat('HH:mm');
  static final DateFormat _activityDateFormat = DateFormat('d MMM yyyy. HH:mm');
  static final DateFormat _cellGroupAttendanceDateFormat = DateFormat('d MMM');
  static const int _recentMeetingsPreviewLimit = 4;

  bool _loading = true;
  Object? _loadError;
  String _statusMessage = 'Loading profile…';
  int _completedSteps = 0;
  int _totalSteps = 2;
  List<CellGroup> _cellGroups = const [];
  UserCellGroupAttendanceSummary? _cellGroupAttendance;
  DevotionalProgressSummary? _devotionalProgress;
  final DevotionalDBManager _devotionalDB = DevotionalDBManager();
  Object? _postsError;
  List<UserActivitySubject> _activitySubjects = const [];
  UserActivityLookupData _activityLookupData = UserActivityLookupData.empty;

  @override
  void initState() {
    super.initState();
    _appContext = Provider.of<AppContext>(context, listen: false);
    _user = _resolveUser(widget.selectedUser);
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadProfileData());
  }

  User _resolveUser(User fallback) {
    return _appContext.userById(fallback.id) ?? fallback;
  }

  String _displayName() {
    return (_appContext.userById(_user.id) ?? _user)
        .nameForViewer(guest: _appContext.isCurrentUserGuest);
  }

  Future<void> _loadProfileData() async {
    setState(() {
      _loading = true;
      _loadError = null;
      _postsError = null;
      _devotionalProgress = null;
      _statusMessage = 'Fetching schedule…';
      _completedSteps = 0;
      _totalSteps = 5;
    });

    try {
      if (_user.roles == null) {
        _user.setRoles(await _scheduleService.fetchRoles(_user.id));
      }
      if (!mounted) return;

      setState(() {
        _completedSteps = 1;
        _statusMessage = 'Updating schedule…';
      });

      await _scheduleService.pruneStaleRoles(
        user: _user,
        eventHeads: _appContext.eventHeads,
      );
      if (!mounted) return;

      setState(() {
        _completedSteps = 2;
        _statusMessage = 'Fetching activity…';
      });

      _user.setActivity(await _userDBManager.fetchActivity(_user.id));
      final activityPreview =
          _user.activity?.preview ?? const <UserActivityRecord>[];
      final activityLookups = await UserActivityLookupLoader.load(
        records: activityPreview,
        appContext: _appContext,
      );
      if (!mounted) return;
      _activityLookupData = activityLookups;
      _activitySubjects = [
        for (final record in activityPreview)
          UserActivitySubjects.resolve(
            record,
            lookups: activityLookups.lookups,
            guest: _appContext.isCurrentUserGuest,
          ),
      ];

      setState(() {
        _completedSteps = 3;
        _statusMessage = 'Fetching cell groups…';
      });

      final cellGroups = await _loadCellGroups();
      if (!mounted) return;

      setState(() {
        _completedSteps = 4;
        _statusMessage = 'Fetching posts…';
      });

      if (widget.showPostsLink && _user.posts == null) {
        await _fetchContributorPosts();
      }
      if (!mounted) return;

      UserCellGroupAttendanceSummary? attendance;
      if (!_appContext.isCurrentUserGuest && cellGroups.isNotEmpty) {
        setState(() {
          _completedSteps = 5;
          _totalSteps = 6;
          _statusMessage = 'Checking cell group attendance…';
        });
        attendance = await UserCellGroupAttendance.load(
          user: _user,
          memberGroups: cellGroups,
        );
      }
      if (!mounted) return;

      DevotionalProgressSummary? devotionals;
      if (DevotionalAccess.showsProfileProgress(
        guest: _appContext.isCurrentUserGuest,
        profileActive: _user.isProfileActive,
        placeholder: _user.isPlaceholder,
      )) {
        devotionals = await _loadDevotionalProgress(cellGroups);
      }
      if (!mounted) return;
      setState(() {
        _loading = false;
        _completedSteps = _totalSteps;
        _statusMessage = 'Done';
        _cellGroups = cellGroups;
        _cellGroupAttendance = attendance;
        _devotionalProgress = devotionals;
      });
    } catch (e, st) {
      debugPrint('Error loading profile: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = LoadFailure.capture(e, st);
      });
    }
  }

  Future<void> _fetchContributorPosts() async {
    try {
      _user.setPosts(await _scheduleService.fetchPosts(_user.id));
      _postsError = null;
    } catch (e, st) {
      debugPrint('Error fetching contributor posts: $e\n$st');
      _postsError = LoadFailure.capture(e, st);
    }
  }

  Future<void> _retryContributorPosts() async {
    await _fetchContributorPosts();
    if (!mounted) return;
    setState(() {});
  }

  bool _canOpenDevotionalNotes() {
    return DevotionalAccess.canOpenNotes(
      viewer: _appContext.currentUser,
      guest: _appContext.isCurrentUserGuest,
      targetUserId: _user.id,
      targetGroups: _cellGroups,
    );
  }

  Future<DevotionalProgressSummary?> _loadDevotionalProgress(
    List<CellGroup> cellGroups,
  ) async {
    try {
      if (DevotionalAccess.canOpenNotes(
        viewer: _appContext.currentUser,
        guest: _appContext.isCurrentUserGuest,
        targetUserId: _user.id,
        targetGroups: cellGroups,
      )) {
        try {
          if (!_appContext.currentUser.isAreaAdmin) {
            await CloudFunctionManager()
                .refreshDevotionalNoteReaders(userId: _user.id);
          }
        } catch (e, st) {
          debugPrint('Devotional note-reader refresh failed: $e\n$st');
        }
      }
      final today = DevotionalLondonDate.todayIso();
      final window = DevotionalLondonDate.recentWindow(today: today);
      final progress = await _devotionalDB.fetchProgressForDates(
        userId: _user.id,
        dates: window,
      );
      var ownOptedIn = false;
      if (_user.id == _appContext.currentUser.id) {
        final member = await _devotionalDB.fetchMember(_user.id);
        ownOptedIn = member?.optedIn == true;
      }
      final summary = DevotionalProgressSummary.fromProgress(
        progress: progress,
        ownOptedIn: ownOptedIn,
        today: today,
      );
      return summary.visible ? summary : null;
    } catch (e, st) {
      debugPrint('Error loading devotional progress: $e\n$st');
      return null;
    }
  }

  Future<List<CellGroup>> _loadCellGroups() async {
    if (!_appContext.isCurrentUserGuest) {
      final activeIds = _appContext.allCellGroups
          .where((g) => !g.isArchived)
          .map((g) => g.id);
      await CellGroupRosterCache.ensureLoaded(activeIds);
    }
    return CellGroupRosterCache.groupsForUser(
      user: _user,
      catalogue: _appContext.allCellGroups,
    );
  }

  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => c.headsEpoch);
    context.select((AppContext c) => c.usersEpoch);
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final canEdit = canEditPlaceholderProfile(
      actor: _appContext.currentUser,
      target: _user,
      leadsCellGroupContainingTarget:
          CellGroupRosterHelpers.actorLeadsGroupContainingUser(
        actor: _appContext.currentUser,
        targetUserId: _user.id,
        catalogue: _appContext.allCellGroups,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        leading: PermalinkAppBarLeading.homeOrNull(context),
        title: Text(_displayName()),
        actions: [
          if (canEdit)
            IconButton(
              icon: const Icon(Icons.edit),
              tooltip: l10n.userProfileEditUser,
              onPressed: _onEditUser,
            ),
        ],
      ),
      body: _buildBody(context, l10n, theme, colorScheme),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final double webHorizontalPadding = ResponsiveLayout.horizontalGutter(
        MediaQuery.sizeOf(context).width,
        narrowPadding: 16);
    final upcomingRoles = UserScheduleService.upcomingRoles(
      user: _user,
      eventHeads: _appContext.eventHeads,
      limit: 3,
    );
    final userTags = UserTagHelpers.tagsForUser(
      user: _user,
      allTags: _appContext.allTags,
      visibleToGuestsOnly: _appContext.isCurrentUserGuest,
    );
    final volunteerRoles = VolunteerRoleHelpers.rolesFor(
      user: _user,
      cellGroupLeaders:
          CellGroupLeaderIndex.fromGroups(_appContext.allCellGroups),
    );

    final isWide = ResponsiveLayout.isWideScreenOf(context);

    final avatar = Hero(
      tag: 'user_avatar_${_user.id}',
      child: MyUserAvatar(_user, radius: isWide ? 56 : 48),
    );
    final profileCard = DecoratedBox(
      decoration: _heroPanelDecoration(colorScheme),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isWide ? 28 : 20,
          vertical: isWide ? 28 : 20,
        ),
        child: Column(
          children: [
            if (_user.imgSrc.isNotEmpty)
              GestureDetector(
                onTap: _onAvatarTap,
                child: avatar,
              )
            else
              avatar,
            const SizedBox(height: 16),
            Text(
              _displayName(),
              style: theme.textTheme.headlineSmall?.copyWith(
                fontFamily: theme.textTheme.displaySmall?.fontFamily,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurface,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.location_on_outlined,
                    size: 16, color: colorScheme.onSurfaceVariant),
                const SizedBox(width: 4),
                Text(
                  _user.location,
                  style: theme.textTheme.bodyLarge
                      ?.copyWith(color: colorScheme.onSurfaceVariant),
                ),
              ],
            ),
            if (volunteerRoles.isNotEmpty) ...[
              const SizedBox(height: 12),
              VolunteerRoleBadgeRow(
                roles: volunteerRoles,
                alignment: WrapAlignment.center,
              ),
            ],
            if (userTags.isNotEmpty) ...[
              const SizedBox(height: 12),
              UserTagChipRow(tags: userTags, alignment: WrapAlignment.center),
            ],
          ],
        ),
      ),
    );

    final Widget details = (_loading || _loadError != null)
        ? SizedBox(
            height: 320,
            child: LoadProgressBody(
              message: _statusMessage,
              completedSteps: _completedSteps,
              totalSteps: _totalSteps,
              error: _loadError,
              errorTitle: 'Could not load profile',
              onRetry: _loadProfileData,
            ),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.userProfileCellGroups,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              if (_cellGroupAttendance != null) ...[
                _buildCellGroupAttendanceBanner(
                  l10n,
                  theme,
                  colorScheme,
                  _cellGroupAttendance!,
                ),
                const SizedBox(height: 8),
              ],
              _buildCellGroupsCard(l10n, theme, colorScheme),
              if (_devotionalProgress != null) ...[
                const SizedBox(height: 16),
                Text(l10n.userProfileDevotionals,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DevotionalProgressBanner(
                  summary: _devotionalProgress!,
                  onOpenJournal: _user.id == _appContext.currentUser.id
                      ? () => AppLinks.openPersonalDevotionals(context)
                      : null,
                  onOpenDay: _canOpenDevotionalNotes()
                      ? (day) => openDevotionalNotes(
                            context: context,
                            target: _user,
                            date: day.date,
                            targetGroups: _cellGroups,
                          )
                      : null,
                ),
                if (_canOpenDevotionalNotes()) ...[
                  const SizedBox(height: 8),
                  Text(
                    l10n.userProfileDevotionalsOpenNotes,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 16),
              Text(l10n.userProfileUpcomingTasks,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              if (upcomingRoles.isEmpty)
                _sectionPanel(
                  colorScheme: colorScheme,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      l10n.userProfileNoUpcomingTasks,
                      style: theme.textTheme.bodyLarge
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
                )
              else
                _sectionPanel(
                  colorScheme: colorScheme,
                  child: Column(
                    children: [
                      for (var i = 0; i < upcomingRoles.length; i++) ...[
                        if (i > 0)
                          const Divider(height: 1, indent: 16, endIndent: 16),
                        _buildPreviewTile(
                            upcomingRoles[i], l10n, theme, colorScheme),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _onViewFullSchedule,
                icon: const Icon(Icons.checklist_rounded),
                label: Text(l10n.userProfileViewFullSchedule),
              ),
              if (widget.showPostsLink) ...[
                const SizedBox(height: 16),
                Text(l10n.userProfileContributorPosts,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                if (_postsError != null)
                  LoadErrorInline(
                    message: l10n.myPostsLoadError,
                    error: _postsError!,
                    onRetry: _retryContributorPosts,
                  )
                else
                  UserContributorPostsPreview(
                    heads: UserScheduleService.recentContributorPosts(
                      user: _user,
                      eventHeads: _appContext.eventHeads,
                    ),
                    emptyMessage: l10n.userProfileNoContributorPosts,
                    onPostUpdated: () => setState(() {}),
                  ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _onViewPosts,
                  icon: const Icon(Icons.article_outlined),
                  label: Text(l10n.userProfileViewPosts),
                ),
              ],
              const SizedBox(height: 16),
              Text(l10n.userProfileRecentActivity,
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              _buildActivityCard(l10n, theme, colorScheme),
              if (_appContext.currentUser.canManageVolunteers) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _onViewAllActivity,
                  icon: const Icon(Icons.history),
                  label: Text(l10n.userProfileViewAllActivity),
                ),
              ],
            ],
          );

    return ListView(
      padding: EdgeInsets.fromLTRB(
          webHorizontalPadding, 16, webHorizontalPadding, 24),
      children: [
        if (_user.isProfileInactive &&
            _appContext.currentUser.canManageVolunteers)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: MaterialBanner(
              leading: Icon(
                Icons.visibility_off_outlined,
                color: colorScheme.onSurfaceVariant,
              ),
              content: Text(
                _user.isProfileArchived
                    ? l10n.volunteersArchivedProfileBanner
                    : l10n.volunteersInactiveProfileBanner,
              ),
              backgroundColor:
                  colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              actions: const [SizedBox.shrink()],
            ),
          ),
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 2, child: profileCard),
              const SizedBox(width: 24),
              Expanded(flex: 3, child: details),
            ],
          )
        else ...[
          profileCard,
          const SizedBox(height: 16),
          details,
        ],
      ],
    );
  }

  Widget _buildCellGroupAttendanceBanner(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
    UserCellGroupAttendanceSummary summary,
  ) {
    final participated = summary.attendedInPastWindow;
    final icon =
        participated ? Icons.check_circle_outline : Icons.event_busy_outlined;
    final iconColor =
        participated ? colorScheme.primary : colorScheme.onSurfaceVariant;
    final recentMeetings = summary.recentMeetings;

    String title;
    if (recentMeetings.isEmpty) {
      title = l10n.userProfileCellGroupNoRecentMeetings;
    } else if (participated) {
      if (summary.meetingsHosted == summary.meetingsParticipated) {
        title = l10n.userProfileCellGroupMeetingsHostedCount(
          summary.meetingsHosted,
        );
      } else if (summary.meetingsHosted == 0) {
        title = l10n.userProfileCellGroupMeetingsAttendedCount(
          summary.meetingsAttended,
        );
      } else {
        title = l10n.userProfileCellGroupMeetingsParticipatedCount(
          summary.meetingsParticipated,
        );
      }
      if (summary.distinctGroupsAttended > 1) {
        title =
            '$title ${l10n.userProfileCellGroupGroupsAttendedSuffix(summary.distinctGroupsAttended)}';
      }
    } else {
      title = l10n.userProfileCellGroupNoAttendanceRecent;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: participated
            ? colorScheme.primary.withValues(alpha: 0.08)
            : colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(icon, color: iconColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: participated
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            if (recentMeetings.isNotEmpty) ...[
              const SizedBox(height: 8),
              Theme(
                data: theme.copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  initiallyExpanded: false,
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  title: Text(
                    l10n.userProfileCellGroupRecentMeetings,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(
                    l10n.userProfileCellGroupRecentMeetingsCount(
                      recentMeetings.length > _recentMeetingsPreviewLimit
                          ? _recentMeetingsPreviewLimit
                          : recentMeetings.length,
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  children: [
                    for (var i = 0;
                        i < recentMeetings.length &&
                            i < _recentMeetingsPreviewLimit;
                        i++) ...[
                      if (i > 0)
                        Divider(
                          height: 1,
                          color:
                              colorScheme.outlineVariant.withValues(alpha: 0.5),
                        ),
                      _buildRecentMeetingTile(
                        recentMeetings[i],
                        l10n,
                        theme,
                        colorScheme,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildRecentMeetingTile(
    UserCellGroupMeetingAttendance row,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final head = row.head;
    final date = head.eventDate;
    final title = head.title.trim().isEmpty
        ? l10n.userProfileUntitledEvent
        : head.title.trim();
    final groupLabel = _groupLabelForMeeting(head);
    final dateLabel =
        date == null ? null : _cellGroupAttendanceDateFormat.format(date);
    final statusLabel = row.hosted
        ? l10n.userProfileCellGroupMeetingHosted
        : row.attended
            ? l10n.userProfileCellGroupMeetingAttended
            : l10n.userProfileCellGroupMeetingMissed;
    final subtitleParts = <String>[
      if (dateLabel != null) dateLabel,
      if (groupLabel != null) groupLabel,
      statusLabel,
    ];
    final statusIcon = row.hosted
        ? Icons.home_outlined
        : row.attended
            ? Icons.check_circle
            : Icons.radio_button_unchecked;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(
        statusIcon,
        color: row.participated
            ? colorScheme.primary
            : colorScheme.onSurfaceVariant,
      ),
      title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        subtitleParts.join(' · '),
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
      trailing: Icon(
        Icons.chevron_right,
        color: colorScheme.onSurfaceVariant,
      ),
      onTap: () => _openCellGroupMeeting(head),
    );
  }

  String? _groupLabelForMeeting(EventHead head) {
    for (final group in _cellGroups) {
      if (head.cellGroupIDs.contains(group.id)) {
        final name = group.name.trim();
        if (name.isNotEmpty) return name;
      }
    }
    return null;
  }

  void _openCellGroupMeeting(EventHead head) {
    AppLinks.openPost(context, id: head.id, extra: head);
  }

  List<User> _leadersForGroup(CellGroup group) {
    final leaders = <User>[];
    for (final uid in group.leaderUserIds) {
      final user = _appContext.userById(uid);
      if (user != null) leaders.add(user);
    }
    return leaders;
  }

  Widget _buildCellGroupsCard(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    if (_cellGroups.isEmpty) {
      return _sectionPanel(
        colorScheme: colorScheme,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l10n.userProfileNoCellGroups,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return _sectionPanel(
      colorScheme: colorScheme,
      child: Column(
        children: [
          for (var i = 0; i < _cellGroups.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            _buildCellGroupTile(_cellGroups[i], theme, colorScheme),
          ],
        ],
      ),
    );
  }

  Widget _buildCellGroupTile(
    CellGroup group,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final cadence = group.cadenceLabel;
    final leaders = _leadersForGroup(group);
    return ListTile(
      leading: leaders.isEmpty
          ? Icon(Icons.groups_outlined, color: colorScheme.primary)
          : SizedBox(
              width: 48,
              height: 40,
              child: MyAvatarStack(
                users: leaders,
                appDir: _appContext.appDir,
                height: 40,
                width: 48,
              ),
            ),
      title: Text(group.name),
      subtitle: cadence.isEmpty ? null : Text(cadence),
      trailing: const Icon(Icons.chevron_right),
      onTap: () {
        AppLinks.openCellGroup(context, id: group.id);
      },
    );
  }

  Widget _buildActivityCard(
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final preview = _user.activity?.preview ?? const <UserActivityRecord>[];
    if (preview.isEmpty) {
      return _sectionPanel(
        colorScheme: colorScheme,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            l10n.userProfileNoRecentActivity,
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return _sectionPanel(
      colorScheme: colorScheme,
      clip: true,
      child: Column(
        children: [
          for (var i = 0; i < preview.length; i++) ...[
            if (i > 0) const Divider(height: 1, indent: 16, endIndent: 16),
            UserActivityTile(
              record: preview[i],
              subject: i < _activitySubjects.length
                  ? _activitySubjects[i]
                  : UserActivitySubjects.resolve(preview[i],
                      guest: _appContext.isCurrentUserGuest),
              dateLabel: _activityDateFormat.format(preview[i].ts),
              lookupData: _activityLookupData,
            ),
          ],
        ],
      ),
    );
  }

  BoxDecoration _heroPanelDecoration(ColorScheme colorScheme) {
    return BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: colorScheme.outlineVariant),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          colorScheme.primary.withValues(alpha: 0.07),
          colorScheme.surfaceContainerLow,
        ],
      ),
    );
  }

  Widget _sectionPanel({
    required ColorScheme colorScheme,
    required Widget child,
    bool clip = false,
  }) {
    final panel = DecoratedBox(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: child,
    );
    if (!clip) return panel;
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: panel,
    );
  }

  Widget _buildPreviewTile(
    UserRoleAssignment role,
    AppLocalizations l10n,
    ThemeData theme,
    ColorScheme colorScheme,
  ) {
    final eventHead = UserScheduleService.eventHeadForRole(
      postID: role.postID,
      eventHeads: _appContext.eventHeads,
    );
    final eventTitle = eventHead?.title ?? l10n.userProfileUntitledEvent;
    final dateLabel = eventHead?.eventDate != null
        ? _eventDateFormat.format(eventHead!.eventDate!)
        : null;
    final timeLabel =
        '${_timeFormat.format(role.start)} - ${_timeFormat.format(role.end)}';

    return ListTile(
      leading: Icon(Icons.event, color: colorScheme.primary),
      title: Text(role.title),
      subtitle: Text(dateLabel == null
          ? timeLabel
          : '$eventTitle · $dateLabel · $timeLabel'),
      isThreeLine: dateLabel != null,
    );
  }

  void _onAvatarTap() {
    if (_user.imgSrc.isEmpty) return;
    HapticFeedback.lightImpact();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewGalleryPage(
          media: [
            GalleryViewer.photoEntry(
              src: _user.imgSrc,
              title: _displayName(),
              heroTag: 'user_avatar_${_user.id}',
            ),
          ],
          initialIndex: 0,
          postId: _user.id,
          logPostView: false,
        ),
      ),
    );
  }

  void _onViewFullSchedule() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewUserRolesPage(
          selectedUser: _user,
          allowPostView: true,
        ),
      ),
    );
  }

  void _onViewPosts() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewUserRolesPage(
          selectedUser: _user,
          allowPostView: true,
          initialTab: 1,
        ),
      ),
    );
  }

  void _onViewAllActivity() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewUserActivityPage(selectedUser: _user),
      ),
    );
  }

  Future<void> _onEditUser() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => EditUserPage(user: _user)),
    );
    if (!mounted) return;
    if (result == true) {
      setState(() {
        _user = _resolveUser(_user);
      });
    }
  }
}
