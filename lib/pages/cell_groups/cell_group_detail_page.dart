import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
import '../../firebase/db_managers/cell_group_db_manager.dart';
import '../../firebase/db_managers/event_db_manager.dart';
import '../../firebase/db_managers/user_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/cell_group_roster.dart';
import '../../models/event/event_head.dart';
import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/cell_group_meeting_setup.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/gallery_viewer.dart';
import '../../utility/placeholder_user_permissions.dart';
import '../../utility/cache/refresh_cooldown.dart';
import '../../utility/map_area.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/user_activity_messages.dart';
import '../../utility/user_activity_recorder.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/devotional_access.dart';
import '../../widgets/cell_groups/cell_group_activity_panel.dart';
import '../../widgets/maps/area_map.dart';
import '../../widgets/common/copy_permalink_button.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/media/cached_image_widget.dart';
import '../../widgets/posts/post_head.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/user_avatar.dart';
import '../personal/devotional_review_page.dart';
import '../personal/select_users_page.dart';
import '../view_gallery_page.dart';
import 'cell_group_surveys_page.dart';
import 'edit_cell_group_page.dart';
import '../../utility/load_error_guidance.dart';

class CellGroupDetailPage extends StatefulWidget {
  const CellGroupDetailPage({super.key, required this.groupId});

  final String groupId;

  @override
  State<CellGroupDetailPage> createState() => _CellGroupDetailPageState();
}

class _CellGroupDetailPageState extends State<CellGroupDetailPage> {
  final CellGroupDBManager _db = CellGroupDBManager();
  final UserDBManager _userDb = UserDBManager();
  bool _loading = true;
  Object? _error;
  CellGroup? _group;
  CellGroupRoster? _roster;
  List<EventHead> _trail = const [];
  List<EventHead> _activityMeetings = const [];
  String? _meetingParentTitle;
  CellGroupMeetingParentIssue? _meetingParentIssue;
  bool _meetingParentLookupFailed = false;
  bool _addingMeeting = false;

  /// Resolved profiles for leaders + roster (avoids showing raw numeric user ids).
  Map<String, User> _usersById = const {};

  @override
  void initState() {
    super.initState();
    Provider.of<AppContext>(context, listen: false)
        .analytics
        .logCellGroup(widget.groupId);
    _load();
  }

  Future<void> _onPullRefresh() async {
    final pref = Provider.of<AppContext>(context, listen: false).sharedPref;
    if (!pref.canRefreshCellGroups) {
      await Future.delayed(kRefreshCooldownBusyWait);
      return;
    }
    await _load();
    if (mounted && _error == null) {
      pref.setCellGroupsRefreshTime();
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final appContext = Provider.of<AppContext>(context, listen: false);
      final group = await _db.fetchGroup(widget.groupId);
      if (group == null) throw StateError('Cell group not found');

      final trail =
          await _db.fetchMeetingTrail(cellGroupId: widget.groupId, limit: 4);
      final activityMeetings = await _db.fetchLinkedMeetingsInActivityWindow();

      CellGroupRoster? roster;
      if (!appContext.isCurrentUserGuest) {
        try {
          roster = await CellGroupSupplementalDBManager(widget.groupId)
              .fetchRoster();
          CellGroupRosterCache.put(widget.groupId, roster);
        } catch (_) {
          roster = null;
        }
      }

      final usersById = await _resolveUsers(
        appContext: appContext,
        leaderIds: group.leaderUserIds,
        roster: roster,
      );

      String? meetingParentTitle;
      CellGroupMeetingParentIssue? meetingParentIssue;
      var meetingParentLookupFailed = false;
      final canCreatePosts =
          !appContext.isCurrentUserGuest && appContext.currentUser.isLeader;
      final parentId = group.meetingParentPostId;
      if (canCreatePosts && parentId != null) {
        try {
          final head = await EventHeadDBManager().fetchHeadIfExists(parentId);
          meetingParentIssue = CellGroupMeetingSetup.parentIssue(
            exists: head != null,
            isPeriodParent: head?.isPeriodParent ?? false,
          );
          if (meetingParentIssue == null) {
            meetingParentTitle = head!.title;
          }
        } catch (_) {
          meetingParentLookupFailed = true;
        }
      }

      if (!mounted) return;
      appContext.addOrUpdateCellGroup(group);
      setState(() {
        _group = group;
        _roster = roster;
        _trail = trail;
        _activityMeetings = activityMeetings;
        _usersById = usersById;
        _meetingParentTitle = meetingParentTitle;
        _meetingParentIssue = meetingParentIssue;
        _meetingParentLookupFailed = meetingParentLookupFailed;
        _loading = false;
      });
    } catch (e, st) {
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(e, st);
        _loading = false;
      });
    }
  }

  /// Look up leaders/members in [AppContext.allUsers], then fetch any gaps.
  Future<Map<String, User>> _resolveUsers({
    required AppContext appContext,
    required Iterable<String> leaderIds,
    required CellGroupRoster? roster,
  }) async {
    final ids = <String>{
      ...leaderIds.where((id) => id.isNotEmpty),
      if (roster != null)
        ...roster.activeMembers
            .where((m) => m.isLinkedUser)
            .map((m) => m.userId),
    };
    if (ids.isEmpty) return const {};

    final resolved = <String, User>{};
    final missing = <String>[];
    for (final id in ids) {
      final local = appContext.userById(id);
      if (local != null) {
        resolved[id] = local;
      } else {
        missing.add(id);
      }
    }

    if (missing.isNotEmpty) {
      final fetched = await Future.wait(missing.map((id) async {
        try {
          return await _userDb.fetchUserByID(id);
        } catch (_) {
          return null;
        }
      }));
      for (final user in fetched) {
        if (user == null) continue;
        resolved[user.id] = user;
        if (appContext.userById(user.id) == null) {
          appContext.addOrUpdateUser(user);
        }
      }
    }

    return resolved;
  }

  User? _userForId(String id) =>
      _usersById[id] ??
      Provider.of<AppContext>(context, listen: false).userById(id);

  String _displayNameFor({User? user, String displayName = ''}) {
    if (user != null) return user.fullname;
    if (displayName.trim().isNotEmpty) return displayName.trim();
    return 'Unknown member';
  }

  bool _canManageRoster(AppContext appContext, CellGroup group) {
    if (appContext.currentUser.isAreaAdmin) return true;
    if (appContext.isCurrentUserGuest) return false;
    if (group.isLeaderUser(appContext.currentUser.id)) return true;
    final authId = AuthManager().currentAuthUID;
    return group.isLeaderAuth(authId);
  }

  bool _canViewRoster(
      AppContext appContext, CellGroup group, CellGroupRoster? roster) {
    if (appContext.isCurrentUserGuest) return false;
    if (_canManageRoster(appContext, group)) return true;
    return roster != null && roster.containsUserId(appContext.currentUser.id);
  }

  /// Opens [SelectUsersPage] and persists the roster when membership changes.
  Future<void> _manageRoster(AppContext appContext, CellGroup group) async {
    final roster = await _ensureRosterLoaded();
    if (!mounted) return;

    final existingLinked = roster.members
        .where((m) => m.isLinkedUser)
        .map((m) => m.userId)
        .toList();
    final isLeader = group.isLeaderUser(appContext.currentUser.id) ||
        appContext.currentUser.isAreaAdmin;

    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectUsersPage(
          selectedUIDs: existingLinked,
          includeCurrentUser: true,
          title: AppLocalizations.of(context)!.cellGroupsManageRoster,
          allowCreatePlaceholder: canCreatePlaceholderUser(
            actor: appContext.currentUser,
            isCellGroupLeader: isLeader,
          ),
          includePlaceholders: true,
          cellGroupIdForPlaceholderCreate: group.id,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final previous = existingLinked.toSet();
    final next = result.toSet();
    if (previous.length == next.length && previous.containsAll(next)) return;

    final freeText = roster.members.where((m) => m.isFreeText).toList();
    final now = DateTime.now();
    final existingById = {
      for (final m in roster.members.where((m) => m.isLinkedUser)) m.userId: m,
    };
    final linked = result.map((uid) {
      final existing = existingById[uid];
      final user = _userForId(uid) ?? appContext.userById(uid);
      final name = user?.fullname ?? existing?.displayName ?? '';
      if (existing != null) {
        if (name.isNotEmpty) existing.setDisplayName(name);
        return existing;
      }
      return CellGroupRosterMember(
        userId: uid,
        displayName: name,
        joinedAt: now,
      );
    }).toList();
    final updated = CellGroupRoster(members: [...linked, ...freeText]);

    await _persistRoster(group: group, roster: updated);
  }

  Future<void> _removeFreeTextMember({
    required CellGroup group,
    required CellGroupRosterMember member,
  }) async {
    final roster = _roster;
    if (roster == null) return;
    final next = List<CellGroupRosterMember>.from(roster.members)
      ..remove(member);
    await _persistRoster(group: group, roster: CellGroupRoster(members: next));
  }

  Future<CellGroupRoster> _ensureRosterLoaded() async {
    final existing = _roster;
    if (existing != null) return existing;
    try {
      final roster =
          await CellGroupSupplementalDBManager(widget.groupId).fetchRoster();
      CellGroupRosterCache.put(widget.groupId, roster);
      if (mounted) setState(() => _roster = roster);
      return roster;
    } catch (_) {
      final empty = CellGroupRoster();
      if (mounted) setState(() => _roster = empty);
      return empty;
    }
  }

  Future<void> _persistRoster({
    required CellGroup group,
    required CellGroupRoster roster,
  }) async {
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: 'Saving members…',
      action: () async {
        await CellGroupSupplementalDBManager(group.id).setRoster(roster);
        CellGroupRosterCache.put(group.id, roster);
        final count = roster.activeCount;
        await CellGroupDBManager()
            .updateMemberCount(id: group.id, memberCount: count);
        group.setMemberCount(count);
        if (!mounted) return;
        final appContext = Provider.of<AppContext>(context, listen: false);
        appContext.addOrUpdateCellGroup(group);
        await UserActivityRecorder().record(
          actorUserId: appContext.currentUser.id,
          log: UserActivityMessages.updatedCellMembers,
          documentId: group.id,
          title: group.name,
        );
      },
    );
    if (!mounted || !ok) return;

    final appContext = Provider.of<AppContext>(context, listen: false);
    final usersById = await _resolveUsers(
      appContext: appContext,
      leaderIds: group.leaderUserIds,
      roster: roster,
    );
    if (!mounted) return;
    setState(() {
      _roster = roster;
      _usersById = usersById;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appContext = Provider.of<AppContext>(context);

    if (_loading) {
      return Scaffold(
        appBar: AppBar(
          leading: PermalinkAppBarLeading.homeOrNull(context),
          title: Text(l10n.cellGroupsSectionTitle),
        ),
        body: const LoadProgressBody(
          message: 'Loading group…',
          completedSteps: 0,
          totalSteps: 1,
        ),
      );
    }
    if (_error != null || _group == null) {
      return Scaffold(
        appBar: AppBar(
          leading: PermalinkAppBarLeading.homeOrNull(context),
          title: Text(l10n.cellGroupsSectionTitle),
        ),
        body: LoadProgressBody(
          message: 'Loading group…',
          completedSteps: 0,
          totalSteps: 1,
          error: _error ?? 'Not found',
          onRetry: _load,
        ),
      );
    }

    final group = _group!;
    final isGuest = appContext.isCurrentUserGuest;
    final canEdit = appContext.currentUser.canManageCellGroups;
    final canRoster = _canManageRoster(appContext, group);
    final showRoster = _canViewRoster(appContext, group, _roster);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isWide =
        ResponsiveLayout.isWideScreen(MediaQuery.sizeOf(context).width);
    final hasKeyGraphic = group.hasKeyGraphic;
    final keySrc = group.keyGraphicSrc;
    // Same edge-to-edge key graphic as viewing a post (phone and wide).
    final double? heroHeight =
        hasKeyGraphic ? MediaQuery.sizeOf(context).height * 0.33 : null;

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _onPullRefresh,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              leading: PermalinkAppBarLeading.homeOrNull(context),
              expandedHeight: heroHeight,
              title: Text(group.name),
              flexibleSpace: (hasKeyGraphic && keySrc != null)
                  ? FlexibleSpaceBar(
                      background: GestureDetector(
                        onTap: () => _openPhoto(keySrc, useHero: false),
                        child: CachedImageWidget(
                          imageUrl: keySrc,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          height: double.infinity,
                        ),
                      ),
                    )
                  : null,
              actions: _buildAppBarActions(
                l10n: l10n,
                group: group,
                canEdit: canEdit,
              ),
            ),
            SliverToBoxAdapter(
              child: ResponsiveContent(
                narrowPadding: 16,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
                  child: _buildDetailSections(
                    l10n: l10n,
                    appContext: appContext,
                    theme: theme,
                    colorScheme: colorScheme,
                    group: group,
                    isGuest: isGuest,
                    canRoster: canRoster,
                    showRoster: showRoster,
                    isWide: isWide,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildAppBarActions({
    required AppLocalizations l10n,
    required CellGroup group,
    required bool canEdit,
  }) {
    return [
      if (canEdit)
        IconButton(
          icon: const Icon(Icons.edit_outlined),
          tooltip: l10n.cellGroupsEdit,
          onPressed: () => _openEditor(group),
        ),
    ];
  }

  Future<void> _openEditor(CellGroup group) async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => EditCellGroupPage(existing: group),
      ),
    );
    if (updated == true && mounted) _load();
  }

  Future<void> _addMeeting(CellGroup group) async {
    if (_addingMeeting) return;
    final l10n = AppLocalizations.of(context)!;
    final parentId = group.meetingParentPostId;
    final templateId = group.meetingTemplateId;
    if (parentId == null || templateId == null) return;

    // Page load already checked the parent. The create route re-fetches
    // parent and template, so this click only opens that URL.
    final knownIssue = _meetingParentIssue;
    if (knownIssue != null) {
      await DialogManager.showAlertDialog(
        context: context,
        title: l10n.cellGroupsMeetingParentInvalidTitle,
        content: knownIssue == CellGroupMeetingParentIssue.notPeriodParent
            ? l10n.cellGroupsMeetingParentNotPeriod
            : l10n.cellGroupsMeetingParentMissing,
        isError: true,
      );
      return;
    }

    setState(() => _addingMeeting = true);
    try {
      await AppLinks.openNewCellGroupMeeting(context, id: group.id);
      if (mounted) await _refreshMeetingTrail(group.id);
    } finally {
      if (mounted) setState(() => _addingMeeting = false);
    }
  }

  Future<void> _refreshMeetingTrail(String cellGroupId) async {
    try {
      final trail =
          await _db.fetchMeetingTrail(cellGroupId: cellGroupId, limit: 4);
      if (!mounted) return;
      setState(() => _trail = trail);
    } catch (_) {
      // The new post is saved; pull to refresh if the trail fetch fails.
    }
  }

  Widget _buildMeetingsBlock({
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppContext appContext,
    required CellGroup group,
    required bool isGuest,
  }) {
    final canCreatePosts = !isGuest && appContext.currentUser.isLeader;
    final canAddMeeting = canCreatePosts && group.hasMeetingPostSetup;
    final canSetupMeetings = appContext.currentUser.canManageCellGroups &&
        !group.hasMeetingPostSetup;
    final caption = _meetingCaption(l10n, canAddMeeting);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                l10n.cellGroupsMeetingTrail,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (canAddMeeting) ...[
              CopyPermalinkButton(
                url: AppLinks.newCellGroupMeetingUrl(group.id),
                iconOnly: true,
              ),
              TextButton.icon(
                onPressed: _addingMeeting ? null : () => _addMeeting(group),
                icon: const Icon(Icons.add, size: 18),
                label: Text(l10n.cellGroupsAddMeeting),
              ),
            ],
          ],
        ),
        if (canSetupMeetings)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _openEditor(group),
              child: Text(l10n.cellGroupsSetupMeetingPosts),
            ),
          ),
        if (caption != null) ...[
          const SizedBox(height: 2),
          Text(
            caption,
            style: theme.textTheme.bodySmall?.copyWith(
              color: _meetingParentIssue != null || _meetingParentLookupFailed
                  ? colorScheme.error
                  : colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (_trail.isEmpty)
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: colorScheme.outlineVariant),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                l10n.cellGroupsMeetingTrailEmpty,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          )
        else
          ..._trail.map((head) => _buildMeetingPostCard(head)),
      ],
    );
  }

  String? _meetingCaption(AppLocalizations l10n, bool canAddMeeting) {
    if (!canAddMeeting) return null;
    if (_meetingParentLookupFailed) {
      return l10n.cellGroupsMeetingParentLookupFailed;
    }
    if (_meetingParentIssue == CellGroupMeetingParentIssue.missing) {
      return l10n.cellGroupsMeetingParentMissing;
    }
    if (_meetingParentIssue == CellGroupMeetingParentIssue.notPeriodParent) {
      return l10n.cellGroupsMeetingParentNotPeriod;
    }
    final title = _meetingParentTitle?.trim() ?? '';
    if (title.isEmpty) return null;
    return l10n.cellGroupsMeetingParentCaption(title);
  }

  Widget _buildDetailSections({
    required AppLocalizations l10n,
    required AppContext appContext,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required CellGroup group,
    required bool isGuest,
    required bool canRoster,
    required bool showRoster,
    required bool isWide,
  }) {
    final aboutCard = _CgSectionCard(
      title: l10n.cellGroupsAboutTitle,
      child: _buildAboutBody(
        l10n: l10n,
        theme: theme,
        colorScheme: colorScheme,
        group: group,
        isGuest: isGuest,
      ),
    );
    final photosCard = group.media.isEmpty
        ? null
        : _CgSectionCard(
            title: l10n.cellGroupsPhotosTitle,
            child: _buildGallery(group, isWide: isWide),
          );
    final leadersCard = isGuest
        ? null
        : _CgSectionCard(
            title: l10n.cellGroupsLeadersLabel,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: _buildLeaders(appContext, group),
            ),
          );
    final rosterMembers = _roster?.activeMembers.toList() ?? const [];
    final spreadMembers = isWide && rosterMembers.length >= 4;
    final membersCard = (showRoster && _roster != null)
        ? _CgSectionCard(
            title: l10n.cellGroupsRosterTitle,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (spreadMembers)
                  _buildRosterSpread(
                    members: rosterMembers,
                    canManage: canRoster,
                    group: group,
                  )
                else
                  ..._buildRosterPreview(
                    appContext: appContext,
                    group: group,
                    roster: _roster!,
                    canManage: canRoster,
                  ),
                if (canRoster) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: () => _manageRoster(appContext, group),
                      icon: const Icon(Icons.group_outlined, size: 18),
                      label: Text(l10n.cellGroupsManageRoster),
                    ),
                  ),
                ],
              ],
            ),
          )
        : null;
    final activityCard = _CgSectionCard(
      title: l10n.cellGroupsDetailActivityTitle,
      child: CellGroupActivityPanel(
        cellGroupId: group.id,
        meetings: _activityMeetings,
      ),
    );
    final meetingsBlock = _buildMeetingsBlock(
      l10n: l10n,
      theme: theme,
      colorScheme: colorScheme,
      appContext: appContext,
      group: group,
      isGuest: isGuest,
    );
    final surveysCard = _buildSurveysCard(
      l10n: l10n,
      theme: theme,
      colorScheme: colorScheme,
      appContext: appContext,
      group: group,
      isGuest: isGuest,
      canManage: canRoster,
    );
    final devotionalsCard = _buildDevotionalsCard(
      l10n: l10n,
      theme: theme,
      colorScheme: colorScheme,
      appContext: appContext,
      group: group,
      isGuest: isGuest,
    );

    final peopleColumn = <Widget>[
      if (leadersCard != null) leadersCard,
      if (membersCard != null) ...[
        if (leadersCard != null) const SizedBox(height: 12),
        membersCard,
      ],
    ];

    if (!isWide || peopleColumn.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          aboutCard,
          if (photosCard != null) ...[
            const SizedBox(height: 12),
            photosCard,
          ],
          const SizedBox(height: 12),
          activityCard,
          if (leadersCard != null) ...[
            const SizedBox(height: 12),
            leadersCard,
          ],
          if (membersCard != null) ...[
            const SizedBox(height: 12),
            membersCard,
          ],
          if (surveysCard != null) ...[
            const SizedBox(height: 12),
            surveysCard,
          ],
          if (devotionalsCard != null) ...[
            const SizedBox(height: 12),
            devotionalsCard,
          ],
          const SizedBox(height: 20),
          meetingsBlock,
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  aboutCard,
                  if (photosCard != null) ...[
                    const SizedBox(height: 12),
                    photosCard,
                  ],
                  const SizedBox(height: 20),
                  meetingsBlock,
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 4,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ...peopleColumn,
                  if (surveysCard != null) ...[
                    const SizedBox(height: 12),
                    surveysCard,
                  ],
                  if (devotionalsCard != null) ...[
                    const SizedBox(height: 12),
                    devotionalsCard,
                  ],
                  const SizedBox(height: 12),
                  activityCard,
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget? _buildSurveysCard({
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppContext appContext,
    required CellGroup group,
    required bool isGuest,
    required bool canManage,
  }) {
    if (isGuest) return null;
    final canReviewShared = !canManage &&
        appContext.currentUser.isProfileActive &&
        appContext.currentUser.isLeader;
    final hint = canManage
        ? l10n.surveysGroupManageHint
        : canReviewShared
            ? l10n.surveysGroupReviewHint
            : l10n.surveysGroupMemberHint;
    return _CgSectionCard(
      title: l10n.surveysTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            hint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          if (canManage || canReviewShared)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CellGroupSurveysPage(
                        group: group,
                        canManage: canManage,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.edit_note_outlined, size: 18),
                label: Text(
                  canManage ? l10n.surveysOpen : l10n.surveysReviewShared,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget? _buildDevotionalsCard({
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required AppContext appContext,
    required CellGroup group,
    required bool isGuest,
  }) {
    if (isGuest) return null;
    if (!DevotionalAccess.showsLeaderReview(
      user: appContext.currentUser,
      guest: false,
      groups: appContext.allCellGroups,
    )) {
      return null;
    }
    final canOpenNotes = DevotionalAccess.canOpenNotes(
      viewer: appContext.currentUser,
      guest: false,
      targetUserId: 'member',
      targetGroups: [group],
    );
    return _CgSectionCard(
      title: l10n.devotionalsTitle,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            canOpenNotes
                ? l10n.devotionalsGroupLeadersHint
                : l10n.devotionalsGroupProgressHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => DevotionalReviewPage(group: group),
                  ),
                );
              },
              icon: const Icon(Icons.calendar_view_week_outlined, size: 18),
              label: Text(l10n.devotionalsReviewOpen),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAreaMap(
    final AppLocalizations l10n,
    final ThemeData theme,
    final ColorScheme colorScheme,
    final CellGroup group,
  ) {
    final radius = MapArea.cellGroupRadiusMeters(group.postcode);
    final latitude = group.latitude;
    final longitude = group.longitude;
    if (!group.hasCoordinates ||
        radius == null ||
        latitude == null ||
        longitude == null) {
      return const [];
    }
    return [
      const SizedBox(height: 12),
      AreaMap(
        maxZoom: MapArea.cellGroupMaxZoom,
        circles: [
          MapAreaCircle(
            latitude: latitude,
            longitude: longitude,
            radiusMeters: radius,
          ),
        ],
      ),
      const SizedBox(height: 4),
      Text(
        l10n.mapApproximateArea,
        style: theme.textTheme.bodySmall?.copyWith(
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    ];
  }

  Widget _buildAboutBody({
    required AppLocalizations l10n,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required CellGroup group,
    required bool isGuest,
  }) {
    final location = group.location.trim();
    final cadence = group.cadenceLabel;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (group.summary.isNotEmpty) ...[
          Text(group.summary, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 12),
        ],
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            if (location.isNotEmpty)
              _CgMetaChip(
                icon: Icons.location_on_outlined,
                label: location,
              ),
            if (group.postcode != null)
              _CgMetaChip(
                icon: Icons.markunread_mailbox_outlined,
                label: group.postcode!,
              ),
            if (cadence.isNotEmpty)
              _CgMetaChip(
                icon: Icons.schedule,
                label: cadence,
              ),
            if (!isGuest)
              _CgMetaChip(
                icon: Icons.people_outline,
                label: l10n.cellGroupsMemberCount(group.memberCount),
              ),
          ],
        ),
        ..._buildAreaMap(l10n, theme, colorScheme, group),
        if (isGuest) ...[
          const SizedBox(height: 12),
          Text(
            l10n.cellGroupsGuestSignInHint,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildGallery(CellGroup group, {required bool isWide}) {
    return SizedBox(
      height: isWide ? 148 : 112,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: group.media.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final src = (group.media[index]['src'] as String?) ?? '';
          if (src.isEmpty) return const SizedBox.shrink();
          final isCover = src == group.keyGraphicSrc;
          return GestureDetector(
            onTap: () => _openPhoto(src, useHero: true),
            child: AspectRatio(
              aspectRatio: 4 / 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedImageWidget(
                      imageUrl: src,
                      fit: BoxFit.cover,
                      heroTag: '${group.id}-$src',
                    ),
                  ),
                  if (isCover)
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          AppLocalizations.of(context)!.cellGroupsCoverPhoto,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openPhoto(String src, {required bool useHero}) {
    final group = _group;
    final groupId = group?.id ?? widget.groupId;
    final name = group?.name ?? '';
    final media = <Map<String, dynamic>>[
      if (group != null)
        for (final entry in group.media)
          if (entry['src'] is String && (entry['src'] as String).isNotEmpty)
            {
              'type': entry['type'] == 'vid' ? 'vid' : 'img',
              'src': entry['src'],
              'title': entry['title'] is String &&
                      (entry['title'] as String).isNotEmpty
                  ? entry['title']
                  : name,
              if (entry['thumbnailSrc'] != null)
                'thumbnailSrc': entry['thumbnailSrc'],
              if (useHero && entry['type'] != 'vid')
                'heroTag': '$groupId-${entry['src']}',
            },
    ];
    if (media.isEmpty && src.isNotEmpty) {
      media.add(GalleryViewer.photoEntry(src: src, title: name));
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ViewGalleryPage(
          media: media,
          initialIndex: GalleryViewer.indexForSrc(media, src),
          postId: groupId,
          useHero: useHero,
          logPostView: false,
        ),
      ),
    );
  }

  Widget _buildMeetingPostCard(EventHead head) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: PostHead(
        thisHead: head,
        updatePost: () {
          if (mounted) setState(() {});
        },
      ),
    );
  }

  List<Widget> _buildLeaders(AppContext appContext, CellGroup group) {
    if (group.leaderUserIds.isEmpty) {
      return [
        Text(
          'No leaders assigned yet',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ];
    }
    return group.leaderUserIds.map((uid) {
      final user = _userForId(uid);
      final name = _displayNameFor(user: user);
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: user != null
            ? MyUserAvatar(user, radius: 20)
            : const CircleAvatar(child: Icon(Icons.person)),
        title: Text(name),
      );
    }).toList();
  }

  List<Widget> _buildRosterPreview({
    required AppContext appContext,
    required CellGroup group,
    required CellGroupRoster roster,
    required bool canManage,
  }) {
    final members = roster.activeMembers.take(8).toList();
    if (members.isEmpty) {
      return [
        Text(
          'No members yet',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ];
    }
    return members.map((m) {
      final user = m.isLinkedUser ? _userForId(m.userId) : null;
      final name = _displayNameFor(
        user: user,
        displayName: m.displayName,
      );
      return ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        leading: user != null
            ? MyUserAvatar(user, radius: 16)
            : CircleAvatar(
                radius: 16,
                child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
              ),
        title: Text(name),
        subtitle: m.isFreeText ? const Text('Name only (legacy)') : null,
        // Linked members are edited via SelectUsersPage; free-text only here.
        trailing: canManage && m.isFreeText
            ? IconButton(
                icon: const Icon(Icons.remove_circle_outline),
                tooltip: 'Remove',
                onPressed: () => _removeFreeTextMember(group: group, member: m),
              )
            : null,
      );
    }).toList();
  }

  Widget _buildRosterSpread({
    required List<CellGroupRosterMember> members,
    required bool canManage,
    required CellGroup group,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = 12.0;
        final columns = constraints.maxWidth >= 480
            ? 3
            : constraints.maxWidth >= 280
                ? 2
                : 1;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;
        return Wrap(
          spacing: spacing,
          runSpacing: 4,
          children: [
            for (final m in members)
              SizedBox(
                width: itemWidth,
                child: Row(
                  children: [
                    _rosterAvatar(m),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _rosterName(m),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (canManage && m.isFreeText)
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        tooltip: 'Remove',
                        onPressed: () =>
                            _removeFreeTextMember(group: group, member: m),
                      ),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _rosterAvatar(CellGroupRosterMember member) {
    final user = member.isLinkedUser ? _userForId(member.userId) : null;
    final name = _rosterName(member);
    if (user != null) return MyUserAvatar(user, radius: 16);
    return CircleAvatar(
      radius: 16,
      child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?'),
    );
  }

  String _rosterName(CellGroupRosterMember member) {
    final user = member.isLinkedUser ? _userForId(member.userId) : null;
    return _displayNameFor(user: user, displayName: member.displayName);
  }
}

class _CgSectionCard extends StatelessWidget {
  const _CgSectionCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}

class _CgMetaChip extends StatelessWidget {
  const _CgMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.labelLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
