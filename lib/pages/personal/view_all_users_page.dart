import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/user.dart';
import '../../models/user_tag.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/after_route_transition.dart';
import '../../utility/app_context.dart';
import '../../utility/placeholder_user_permissions.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/cell_group_roster_helpers.dart';
import '../../utility/cache/refresh_cooldown.dart';
import '../../utility/people_directory_query.dart';
import '../../utility/people_directory_sections.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/catalog/user_tag_helpers.dart';
import '../../utility/users_repository.dart';
import '../../utility/catalog/volunteer_locations.dart';
import '../../utility/volunteer_role_helpers.dart';
import '../../utility/app_links.dart';
import '../../widgets/common/action_sheet.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/personal/people_directory_band.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/user_avatar.dart';
import '../../widgets/catalog/user_tag_chip.dart';
import '../../widgets/catalog/user_tag_graphic.dart';
import '../../widgets/volunteer_role_badge.dart';
import 'edit_user_page.dart';
import 'register_user_page.dart';

enum _VolunteerSortMode { surname, tags }

class ViewAllUsersPage extends StatefulWidget {
  const ViewAllUsersPage({super.key});

  @override
  State<ViewAllUsersPage> createState() => _ViewAllUsersPageState();
}

class _ViewAllUsersPageState extends State<ViewAllUsersPage> {
  final TextEditingController _searchController = TextEditingController();
  final UsersRepository _usersRepository = UsersRepository();
  bool _isSearching = false;
  String _searchQuery = '';
  late String _locationFilter;
  Set<String> _selectedTagIDs = {};
  Set<VolunteerRoleKind> _selectedRoles = {};
  _VolunteerSortMode _sortMode = _VolunteerSortMode.surname;
  bool _placeholdersOnly = false;
  bool _showInactive = false;
  bool _servingOnly = false;
  bool _refreshing = false;
  String? _refreshError;
  final AfterRouteTransition _afterOpen = AfterRouteTransition();
  int? _filteredUsersKey;
  List<User>? _filteredUsersCache;

  @override
  void initState() {
    super.initState();
    final appContext = Provider.of<AppContext>(context, listen: false);
    appContext.analytics.logPeopleDirectory();
    final assignable =
        VolunteerLocations.assignableFrom(appContext.allLocations);
    _locationFilter = VolunteerLocations.defaultFilterForUser(
      appContext.currentUser.location,
      assignable,
    );
    // Cache-aware refresh: skips Firestore when lastUpdate matches.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _afterOpen.schedule(this, () {
        _refreshDirectoryAfterOpen();
      });
    });
  }

  Future<void> _refreshDirectoryAfterOpen() async {
    await _refreshUsersFromServer(ignoreCooldown: true);
    if (!mounted) return;
    await _ensureCellGroupRostersLoaded();
  }

  @override
  void dispose() {
    _afterOpen.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _ensureCellGroupRostersLoaded() async {
    if (!mounted) return;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final ids = appContext.allCellGroups
        .where((group) => !group.isArchived)
        .map((group) => group.id)
        .toList();
    final missing = ids.any(
      (id) => id.isNotEmpty && !CellGroupRosterCache.isLoaded(id),
    );
    await CellGroupRosterCache.ensureLoaded(ids);
    if (mounted && missing) setState(() {});
  }

  Set<String> _ledMemberIds(AppContext appContext) {
    return CellGroupRosterHelpers.activeLinkedUserIdsLedBy(
      actor: appContext.currentUser,
      catalogue: appContext.allCellGroups,
    );
  }

  Future<void> _refreshUsersFromServer({
    bool forceRefresh = false,
    bool ignoreCooldown = false,
  }) async {
    if (!mounted || _refreshing) return;
    final pref = Provider.of<AppContext>(context, listen: false).sharedPref;
    if (!forceRefresh && !ignoreCooldown && !pref.canRefreshUsers) {
      await Future.delayed(kRefreshCooldownBusyWait);
      return;
    }

    setState(() {
      _refreshing = true;
      _refreshError = null;
    });

    try {
      final users =
          await _usersRepository.fetchUsers(forceRefresh: forceRefresh);
      if (!mounted) return;

      final appContext = Provider.of<AppContext>(context, listen: false);
      final currentId = appContext.currentUser.id;
      appContext.setAllUsers(users);

      final refreshedCurrent = users.where((u) => u.id == currentId);
      if (refreshedCurrent.isNotEmpty) {
        appContext.setCurrentUser(refreshedCurrent.first);
      }

      pref.setUsersRefreshTime();
      if (!mounted) return;

      _logDirectorySnapshot(
        allUsers: users,
        filtered: _filteredUsers(
          users,
          appContext.allTags,
          CellGroupLeaderIndex.fromGroups(appContext.allCellGroups),
        ),
        source: 'firestore-refresh',
      );
    } catch (e, st) {
      debugPrint('[PeopleDirectory] refresh failed: $e\n$st');
      if (mounted) {
        setState(() => _refreshError = e.toString());
      }
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  void _logDirectorySnapshot({
    required List<User> allUsers,
    required List<User> filtered,
    required String source,
  }) {
    if (!kDebugMode) return;

    var linked = 0;
    var placeholder = 0;
    var emptyAuthNotPlaceholder = 0;
    final locationCounts = <String, int>{};

    for (final u in allUsers) {
      final hasAuth = u.authID.trim().isNotEmpty;
      if (hasAuth) linked++;
      if (u.isPlaceholder) {
        placeholder++;
      } else if (!hasAuth) {
        emptyAuthNotPlaceholder++;
      }
      locationCounts.update(
          u.location.isEmpty ? '(empty)' : u.location, (c) => c + 1,
          ifAbsent: () => 1);
    }

    final filteredLocations = <String, int>{};
    for (final u in filtered) {
      filteredLocations.update(
        u.location.isEmpty ? '(empty)' : u.location,
        (c) => c + 1,
        ifAbsent: () => 1,
      );
    }

    final sample = filtered
        .take(20)
        .map((u) =>
            '${u.fullname}[id=${u.id} auth=${u.authID.isEmpty ? 'no' : 'yes'} ph=${u.isPlaceholder} loc=${u.location}]')
        .join(' | ');

    debugPrint(
      '[PeopleDirectory] source=$source '
      'all=${allUsers.length} filtered=${filtered.length} '
      'linked=$linked placeholder=$placeholder emptyAuthNotPh=$emptyAuthNotPlaceholder '
      'showPh=$_placeholdersOnly servingOnly=$_servingOnly locationFilter=$_locationFilter '
      'tags=${_selectedTagIDs.length} roles=${_selectedRoles.length} '
      'allByLoc=$locationCounts filteredByLoc=$filteredLocations',
    );
    if (sample.isNotEmpty) {
      debugPrint('[PeopleDirectory] sample: $sample');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isWide = ResponsiveLayout.isWideScreen(screenWidth);
    final double horizontalPadding = isWide
        ? ((screenWidth - ResponsiveLayout.maxContentWidth(screenWidth)) / 2)
            .clamp(16.0, double.infinity)
        : 0.0;
    final double filterHorizontalPadding =
        horizontalPadding > 0 ? horizontalPadding : 16.0;

    return Consumer<AppContext>(builder: (context, appContext, child) {
      final cellGroupLeaders =
          CellGroupLeaderIndex.fromGroups(appContext.allCellGroups);
      final ledMemberIds = _ledMemberIds(appContext);
      final filteredUsers = _filteredUsers(
        appContext.allUsers,
        appContext.allTags,
        cellGroupLeaders,
      );
      final unfilteredSearchMatches = _searchQuery.trim().isEmpty
          ? const <User>[]
          : PeopleDirectoryQuery.searchWithoutRefineFilters(
              allUsers: appContext.allUsers,
              viewer: appContext.currentUser,
              searchQuery: _searchQuery,
              cellGroupMemberIdsLedByViewer: ledMemberIds,
            );
      final showingUnfilteredSearchFallback =
          filteredUsers.isEmpty && unfilteredSearchMatches.isNotEmpty;
      final listUsers = showingUnfilteredSearchFallback
          ? unfilteredSearchMatches
          : filteredUsers;
      final canEdit = appContext.currentUser.canManageVolunteers;
      final activeTags = appContext.allTags.where((tag) {
        if (!tag.isActive) return false;
        if (appContext.isCurrentUserGuest && !tag.visibleToGuests) {
          return false;
        }
        return true;
      }).toList();

      final locationCover = VolunteerLocations.keyGraphicSrcForName(
        locations: appContext.allLocations,
        name: _locationFilter,
      );

      return Scaffold(
          appBar: AppBar(
            leading: PermalinkAppBarLeading.homeOrNull(context),
            title: _isSearching
                ? AppSearchBar(
                    controller: _searchController,
                    hintText: l10n.volunteersSearchHint,
                    inAppBar: true,
                    autofocus: true,
                    onChanged: (value) {
                      setState(() {
                        _searchQuery = value;
                      });
                    },
                  )
                : Text(_pageTitle(l10n)),
            actions: [
              if (!_isSearching)
                IconButton(
                  icon: _refreshing
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.refresh),
                  tooltip: 'Refresh people',
                  onPressed:
                      _refreshing ? null : () => _refreshUsersFromServer(),
                ),
              if (!_isSearching)
                IconButton(
                  tooltip: l10n.volunteersFilterTooltip,
                  onPressed: () => _showFilterSheet(
                    activeTags: activeTags,
                    canEdit: canEdit,
                    appContext: appContext,
                    cellGroupLeaders: cellGroupLeaders,
                  ),
                  icon: Badge(
                    isLabelVisible: _activeFilterCount(appContext) > 0,
                    label: Text('${_activeFilterCount(appContext)}'),
                    child: const Icon(Icons.tune),
                  ),
                ),
              IconButton(
                icon: Icon(_isSearching ? Icons.close : Icons.search),
                onPressed: () {
                  setState(() {
                    if (_isSearching) {
                      _isSearching = false;
                      _searchQuery = '';
                      _searchController.clear();
                    } else {
                      _isSearching = true;
                    }
                  });
                },
              ),
            ],
          ),
          floatingActionButton: canEdit
              ? FloatingActionButton.extended(
                  icon: const Icon(Icons.person_add),
                  onPressed: _addUserClick,
                  label: Text(l10n.registerUser),
                )
              : null,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_refreshError != null)
                ColoredBox(
                  color: Theme.of(context).colorScheme.errorContainer,
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Could not refresh people. Tap retry to download again.',
                            style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onErrorContainer),
                          ),
                        ),
                        TextButton(
                          onPressed: () =>
                              _refreshUsersFromServer(forceRefresh: true),
                          child: const Text('Retry'),
                        ),
                        IconButton(
                          onPressed: () => setState(() => _refreshError = null),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                ),
              Expanded(
                child: _buildSectionedUserList(
                  users: listUsers,
                  allTags: appContext.allTags,
                  cellGroupLeaders: cellGroupLeaders,
                  ledMemberIds: ledMemberIds,
                  appContext: appContext,
                  horizontalPadding: horizontalPadding,
                  headerPadding: filterHorizontalPadding,
                  isWide: isWide,
                  l10n: l10n,
                  locationCover: locationCover,
                  showingUnfilteredSearchFallback:
                      showingUnfilteredSearchFallback,
                  unfilteredMatchCount: unfilteredSearchMatches.length,
                ),
              ),
            ],
          ));
    });
  }

  String _defaultLocationFilter(AppContext appContext) {
    return VolunteerLocations.defaultFilterForUser(
      appContext.currentUser.location,
      VolunteerLocations.assignableFrom(appContext.allLocations),
    );
  }

  bool _locationFilterIsNonDefault(AppContext appContext) =>
      _locationFilter != _defaultLocationFilter(appContext);

  int _activeFilterCount(AppContext appContext) {
    var count = 0;
    if (_locationFilterIsNonDefault(appContext)) count++;
    if (_servingOnly) count++;
    if (_placeholdersOnly) count++;
    if (_showInactive) count++;
    if (_sortMode != _VolunteerSortMode.surname) count++;
    count += _selectedRoles.length;
    count += _selectedTagIDs.length;
    return count;
  }

  bool _hasNonDefaultFilters(AppContext appContext) =>
      _activeFilterCount(appContext) > 0;

  List<String> _filterSummaryParts(
    AppLocalizations l10n,
    AppContext appContext,
  ) {
    final parts = <String>[];
    if (_locationFilterIsNonDefault(appContext)) {
      parts.add(_locationFilter == VolunteerLocations.all
          ? l10n.volunteersFilterAll
          : _locationFilter);
    }
    if (_servingOnly) parts.add(l10n.volunteersFilterServing);
    if (_placeholdersOnly) parts.add(l10n.volunteersShowPlaceholders);
    if (_showInactive) parts.add(l10n.volunteersShowInactive);
    if (_sortMode == _VolunteerSortMode.tags) {
      parts.add(l10n.volunteersSortTags);
    }
    if (_selectedRoles.contains(VolunteerRoleKind.leader)) {
      parts.add(l10n.volunteersFilterLeaders);
    }
    if (_selectedRoles.contains(VolunteerRoleKind.areaAdmin)) {
      parts.add(l10n.volunteersFilterAdmins);
    }
    if (_selectedRoles.contains(VolunteerRoleKind.cellGroupLeader)) {
      parts.add(l10n.volunteersFilterCellGroupLeaders);
    }
    if (_selectedTagIDs.isNotEmpty) {
      parts.add(l10n.volunteersFilterTagsCount(_selectedTagIDs.length));
    }
    return parts;
  }

  void _clearFilters() {
    HapticFeedback.selectionClick();
    final appContext = Provider.of<AppContext>(context, listen: false);
    setState(() {
      _locationFilter = _defaultLocationFilter(appContext);
      _servingOnly = false;
      _placeholdersOnly = false;
      _showInactive = false;
      _sortMode = _VolunteerSortMode.surname;
      _selectedRoles = {};
      _selectedTagIDs = {};
    });
  }

  /// Widens search so name matches are not hidden by location / Serving / roles.
  void _widenSearchFilters() {
    HapticFeedback.selectionClick();
    setState(() {
      _locationFilter = VolunteerLocations.all;
      _servingOnly = false;
      _placeholdersOnly = false;
      _selectedRoles = {};
      _selectedTagIDs = {};
    });
  }

  Widget _buildListHeader({
    required AppLocalizations l10n,
    required int count,
    required double horizontalPadding,
    required AppContext appContext,
  }) {
    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 8),
      child: Row(
        children: [
          Text(
            l10n.volunteersShowingCount(count),
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const Spacer(),
          if (_hasNonDefaultFilters(appContext))
            TextButton(
              onPressed: _clearFilters,
              child: Text(l10n.volunteersClearFilters),
            ),
        ],
      ),
    );
  }

  Widget _buildActiveFiltersBanner({
    required AppLocalizations l10n,
    required double horizontalPadding,
    required AppContext appContext,
  }) {
    final parts = _filterSummaryParts(l10n, appContext);
    if (parts.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final accent = colorScheme.primary;

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 8),
      child: Material(
        color: accent.withValues(alpha: 0.08),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: accent.withValues(alpha: 0.25)),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: _clearFilters,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Icon(Icons.tune, size: 16, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.volunteersShowing(parts.join(' · ')),
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: accent,
                    ),
                  ),
                ),
                Icon(Icons.close, size: 16, color: accent),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnfilteredSearchBanner({
    required AppLocalizations l10n,
    required int count,
    required double horizontalPadding,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    final accent = colorScheme.tertiary;

    return Padding(
      padding: EdgeInsets.fromLTRB(horizontalPadding, 0, horizontalPadding, 8),
      child: Material(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.filter_alt_off_outlined, size: 20, color: accent),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.volunteersSearchWithoutFiltersBanner(count),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                    ),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: _widenSearchFilters,
                        style: TextButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 32),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(l10n.volunteersWidenSearch),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  bool get _useLetterSections =>
      _sortMode == _VolunteerSortMode.surname && _searchQuery.isEmpty;

  Widget _buildSectionedUserList({
    required List<User> users,
    required List<UserTag> allTags,
    required CellGroupLeaderIndex cellGroupLeaders,
    required Set<String> ledMemberIds,
    required AppContext appContext,
    required double horizontalPadding,
    required double headerPadding,
    required bool isWide,
    required AppLocalizations l10n,
    required String? locationCover,
    required bool showingUnfilteredSearchFallback,
    required int unfilteredMatchCount,
  }) {
    final crossAxisExtent = isWide
        ? (MediaQuery.sizeOf(context).width - horizontalPadding * 2)
            .clamp(0.0, double.infinity)
        : 0.0;
    final lines = PeopleDirectorySections.scrollLines(
      users: users,
      useLetterSections: _useLetterSections,
      groupSurnames: false,
      peoplePerRow: isWide
          ? PeopleDirectoryGrid.crossAxisCount(crossAxisExtent.toDouble())
          : 1,
    );

    return CustomScrollView(
      slivers: [
        if (locationCover != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(headerPadding, 8, headerPadding, 4),
              child: UserTagGraphic(
                imageUrl: locationCover,
                height: MediaQuery.sizeOf(context).height * 0.33,
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(headerPadding, 0, headerPadding, 4),
            child: Text(
              l10n.volunteersDirectoryIntro,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: _buildListHeader(
            l10n: l10n,
            count: users.length,
            horizontalPadding: headerPadding,
            appContext: appContext,
          ),
        ),
        if (_hasNonDefaultFilters(appContext))
          SliverToBoxAdapter(
            child: _buildActiveFiltersBanner(
              l10n: l10n,
              horizontalPadding: headerPadding,
              appContext: appContext,
            ),
          ),
        if (showingUnfilteredSearchFallback)
          SliverToBoxAdapter(
            child: _buildUnfilteredSearchBanner(
              l10n: l10n,
              count: unfilteredMatchCount,
              horizontalPadding: headerPadding,
            ),
          ),
        if (users.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Padding(
                padding:
                    EdgeInsets.symmetric(horizontal: horizontalPadding + 16),
                child: Text(
                  _emptyMessage(l10n),
                  style: Theme.of(context).textTheme.bodyLarge,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else ...[
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (context, index) => _buildDirectoryLine(
                line: lines[index],
                spacedBelow: isWide &&
                    index + 1 < lines.length &&
                    lines[index + 1].isPeople,
                allTags: allTags,
                cellGroupLeaders: cellGroupLeaders,
                ledMemberIds: ledMemberIds,
                appContext: appContext,
                horizontalPadding: horizontalPadding,
                crossAxisExtent: crossAxisExtent.toDouble(),
                isWide: isWide,
                l10n: l10n,
              ),
              childCount: lines.length,
              addAutomaticKeepAlives: false,
              findChildIndexCallback: (key) =>
                  PeopleDirectorySections.indexForKey(lines, key),
            ),
          ),
          const SliverPadding(padding: EdgeInsets.only(bottom: 88)),
        ],
      ],
    );
  }

  Widget _buildDirectoryLine({
    required PeopleDirectoryScrollLine line,
    required bool spacedBelow,
    required List<UserTag> allTags,
    required CellGroupLeaderIndex cellGroupLeaders,
    required Set<String> ledMemberIds,
    required AppContext appContext,
    required double horizontalPadding,
    required double crossAxisExtent,
    required bool isWide,
    required AppLocalizations l10n,
  }) {
    final Widget child;
    if (line.isLetter) {
      child = _buildLetterHeader(
        line.letter!,
        horizontalPadding: horizontalPadding,
      );
    } else if (isWide) {
      child = Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: PeopleDirectoryBand(
          crossAxisExtent: crossAxisExtent,
          mainAxisExtent: 92,
          spacedBelow: spacedBelow,
          children: [
            for (final user in line.users)
              _buildUserGridCard(
                user: user,
                allTags: allTags,
                cellGroupLeaders: cellGroupLeaders,
                ledMemberIds: ledMemberIds,
                appContext: appContext,
                l10n: l10n,
              ),
          ],
        ),
      );
    } else {
      child = _buildUserListTile(
        user: line.users.single,
        allTags: allTags,
        cellGroupLeaders: cellGroupLeaders,
        ledMemberIds: ledMemberIds,
        appContext: appContext,
        l10n: l10n,
      );
    }

    return KeyedSubtree(
      key: ValueKey(line.storageKey),
      child: child,
    );
  }

  Widget _buildLetterHeader(
    String letter, {
    required double horizontalPadding,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding:
          EdgeInsets.fromLTRB(horizontalPadding + 4, 12, horizontalPadding, 4),
      child: Text(
        letter,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w600,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildUserListTile({
    required User user,
    required List<UserTag> allTags,
    required CellGroupLeaderIndex cellGroupLeaders,
    required Set<String> ledMemberIds,
    required AppContext appContext,
    required AppLocalizations l10n,
  }) {
    final userTags = UserTagHelpers.tagsForUser(
      user: user,
      allTags: allTags,
      visibleToGuestsOnly: appContext.isCurrentUserGuest,
    );
    final roles = VolunteerRoleHelpers.rolesFor(
      user: user,
      cellGroupLeaders: cellGroupLeaders,
    );
    final canEditUser = canEditPlaceholderProfile(
      actor: appContext.currentUser,
      target: user,
      leadsCellGroupContainingTarget: ledMemberIds.contains(user.id),
    );
    final meta = _compactPersonMeta(roles: roles, tags: userTags);

    return ListTile(
      title: Text(user.fullname),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            _personLocationLine(user, l10n),
          ),
          if (meta != null) meta,
        ],
      ),
      isThreeLine: meta != null,
      leading: Hero(
        tag: 'user_avatar_${user.id}',
        child: MyUserAvatar(user),
      ),
      onTap: () => _onUserTap(user),
      onLongPress: canEditUser ? () => _navigateToEditUser(user) : null,
    );
  }

  Widget _buildUserGridCard({
    required User user,
    required List<UserTag> allTags,
    required CellGroupLeaderIndex cellGroupLeaders,
    required Set<String> ledMemberIds,
    required AppContext appContext,
    required AppLocalizations l10n,
  }) {
    final userTags = UserTagHelpers.tagsForUser(
      user: user,
      allTags: allTags,
      visibleToGuestsOnly: appContext.isCurrentUserGuest,
    );
    final roles = VolunteerRoleHelpers.rolesFor(
      user: user,
      cellGroupLeaders: cellGroupLeaders,
    );
    final canEditUser = canEditPlaceholderProfile(
      actor: appContext.currentUser,
      target: user,
      leadsCellGroupContainingTarget: ledMemberIds.contains(user.id),
    );
    final theme = Theme.of(context);
    final meta = _compactPersonMeta(roles: roles, tags: userTags);

    final colorScheme = theme.colorScheme;
    return Material(
      color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _onUserTap(user),
        onLongPress: canEditUser ? () => _navigateToEditUser(user) : null,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Hero(
                tag: 'user_avatar_${user.id}',
                child: MyUserAvatar(user, radius: 28),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      user.fullname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _personLocationLine(user, l10n),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (meta != null) meta,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// At most two chips: leadership roles first, then one team tag.
  Widget? _compactPersonMeta({
    required Set<VolunteerRoleKind> roles,
    required List<UserTag> tags,
  }) {
    final chips = <Widget>[];
    final roleBadges = VolunteerRoleBadgeRow.ordered(roles);
    for (final role in roleBadges.take(1)) {
      chips.add(VolunteerRoleBadge(role: role, dense: true));
    }
    if (chips.length < 2 && tags.isNotEmpty) {
      chips.add(UserTagChip(tag: tags.first, dense: true));
    }
    if (chips.isEmpty) return null;

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: chips,
      ),
    );
  }

  void _setDirectoryShow({
    required bool servingOnly,
    required bool placeholdersOnly,
  }) {
    _servingOnly = servingOnly;
    _placeholdersOnly = placeholdersOnly;
    if (placeholdersOnly && !servingOnly) {
      _selectedRoles = {};
      _selectedTagIDs = {};
    }
  }

  String _directoryShowHint(AppLocalizations l10n) {
    if (_servingOnly && _placeholdersOnly) {
      return l10n.volunteersFilterAudienceHintBoth;
    }
    if (_placeholdersOnly) return l10n.volunteersFilterAudienceHintPlaceholders;
    if (_servingOnly) return l10n.volunteersFilterServingSubtitle;
    return l10n.volunteersFilterAudienceHintEveryone;
  }

  Widget _buildShowFilterControls({
    required AppLocalizations l10n,
    required bool showPlaceholdersOption,
    required void Function(VoidCallback update) refreshSheet,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilterChip(
                label: Text(l10n.volunteersFilterEveryone),
                selected: !_servingOnly && !_placeholdersOnly,
                onSelected: (selected) {
                  if (!selected) return;
                  refreshSheet(() => _setDirectoryShow(
                        servingOnly: false,
                        placeholdersOnly: false,
                      ));
                },
              ),
              FilterChip(
                label: Text(l10n.volunteersFilterServing),
                selected: _servingOnly,
                onSelected: (selected) => refreshSheet(() => _setDirectoryShow(
                      servingOnly: selected,
                      placeholdersOnly: _placeholdersOnly,
                    )),
              ),
              if (showPlaceholdersOption)
                FilterChip(
                  label: Text(l10n.volunteersShowPlaceholders),
                  selected: _placeholdersOnly,
                  onSelected: (selected) => refreshSheet(
                    () => _setDirectoryShow(
                      servingOnly: _servingOnly,
                      placeholdersOnly: selected,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _directoryShowHint(l10n),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _filterSectionLabel(String label) {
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

  void _showFilterSheet({
    required List<UserTag> activeTags,
    required bool canEdit,
    required AppContext appContext,
    required CellGroupLeaderIndex cellGroupLeaders,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final ledMemberIds = _ledMemberIds(appContext);
    final showPlaceholdersOption = canEdit ||
        appContext.allUsers.any((u) =>
            isTransientVolunteerPlaceholder(u) &&
            u.createdByUserID == appContext.currentUser.id) ||
        appContext.allUsers
            .any((u) => u.isPlaceholder && ledMemberIds.contains(u.id));

    HapticFeedback.lightImpact();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            void refreshSheet(VoidCallback update) {
              setSheetState(update);
              setState(update);
              _logDirectorySnapshot(
                allUsers: appContext.allUsers,
                filtered: _filteredUsers(
                  appContext.allUsers,
                  appContext.allTags,
                  cellGroupLeaders,
                ),
                source: 'filter-sheet',
              );
            }

            return ActionSheetShell(
              icon: Icons.tune,
              title: l10n.volunteersFilterSheetTitle,
              subtitle: l10n.volunteersFilterSheetSubtitle,
              children: [
                _filterSectionLabel(l10n.volunteersFilterLocationSection),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: VolunteerLocations.filterOptionsFrom(
                            appContext.allLocations)
                        .map((location) {
                      final label = location == VolunteerLocations.all
                          ? l10n.volunteersFilterAll
                          : location;
                      return FilterChip(
                        label: Text(label),
                        selected: _locationFilter == location,
                        onSelected: (selected) {
                          if (!selected) return;
                          refreshSheet(() => _locationFilter = location);
                        },
                      );
                    }).toList(),
                  ),
                ),
                _filterSectionLabel(l10n.volunteersFilterShowSection),
                _buildShowFilterControls(
                  l10n: l10n,
                  showPlaceholdersOption: showPlaceholdersOption,
                  refreshSheet: refreshSheet,
                ),
                if (canEdit)
                  SwitchListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                    title: Text(l10n.volunteersShowInactive),
                    subtitle: Text(l10n.volunteersStatusHelper),
                    value: _showInactive,
                    onChanged: (value) =>
                        refreshSheet(() => _showInactive = value),
                  ),
                _filterSectionLabel(l10n.volunteersSortLabel),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      FilterChip(
                        label: Text(l10n.volunteersSortSurname),
                        selected: _sortMode == _VolunteerSortMode.surname,
                        onSelected: (selected) {
                          if (!selected) return;
                          refreshSheet(
                              () => _sortMode = _VolunteerSortMode.surname);
                        },
                      ),
                      FilterChip(
                        label: Text(l10n.volunteersSortTags),
                        selected: _sortMode == _VolunteerSortMode.tags,
                        onSelected: (selected) {
                          if (!selected) return;
                          refreshSheet(
                              () => _sortMode = _VolunteerSortMode.tags);
                        },
                      ),
                    ],
                  ),
                ),
                if (!_placeholdersOnly || _servingOnly) ...[
                  _filterSectionLabel(l10n.volunteersFilterRolesSection),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilterChip(
                          label: Text(l10n.volunteersFilterLeaders),
                          selected:
                              _selectedRoles.contains(VolunteerRoleKind.leader),
                          onSelected: (selected) => refreshSheet(() {
                            _selectedRoles = selected
                                ? VolunteerRoleHelpers.toggleRole(
                                    current: _selectedRoles,
                                    role: VolunteerRoleKind.leader,
                                  )
                                : (Set<VolunteerRoleKind>.from(_selectedRoles)
                                  ..remove(VolunteerRoleKind.leader));
                          }),
                        ),
                        FilterChip(
                          label: Text(l10n.volunteersFilterAdmins),
                          selected: _selectedRoles
                              .contains(VolunteerRoleKind.areaAdmin),
                          onSelected: (selected) => refreshSheet(() {
                            _selectedRoles = selected
                                ? VolunteerRoleHelpers.toggleRole(
                                    current: _selectedRoles,
                                    role: VolunteerRoleKind.areaAdmin,
                                  )
                                : (Set<VolunteerRoleKind>.from(_selectedRoles)
                                  ..remove(VolunteerRoleKind.areaAdmin));
                          }),
                        ),
                        FilterChip(
                          label: Text(l10n.volunteersFilterCellGroupLeaders),
                          selected: _selectedRoles
                              .contains(VolunteerRoleKind.cellGroupLeader),
                          onSelected: (selected) => refreshSheet(() {
                            _selectedRoles = selected
                                ? VolunteerRoleHelpers.toggleRole(
                                    current: _selectedRoles,
                                    role: VolunteerRoleKind.cellGroupLeader,
                                  )
                                : (Set<VolunteerRoleKind>.from(_selectedRoles)
                                  ..remove(VolunteerRoleKind.cellGroupLeader));
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
                if (activeTags.isNotEmpty &&
                    (!_placeholdersOnly || _servingOnly)) ...[
                  _filterSectionLabel(l10n.volunteersFilterTeamsSection),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: activeTags.map((tag) {
                        final selected = _selectedTagIDs.contains(tag.id);
                        return UserTagChip(
                          tag: tag,
                          selected: selected,
                          onTap: () => refreshSheet(() {
                            _selectedTagIDs = Set<String>.from(_selectedTagIDs);
                            if (selected) {
                              _selectedTagIDs.remove(tag.id);
                            } else {
                              _selectedTagIDs.add(tag.id);
                            }
                          }),
                        );
                      }).toList(),
                    ),
                  ),
                ],
                if (_hasNonDefaultFilters(appContext))
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton(
                        onPressed: () => refreshSheet(() {
                          _locationFilter = _defaultLocationFilter(appContext);
                          _servingOnly = false;
                          _placeholdersOnly = false;
                          _showInactive = false;
                          _sortMode = _VolunteerSortMode.surname;
                          _selectedRoles = {};
                          _selectedTagIDs = {};
                        }),
                        child: Text(l10n.volunteersClearFilters),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  List<User> _filteredUsers(
    List<User> allUsers,
    List<UserTag> allTags,
    CellGroupLeaderIndex cellGroupLeaders,
  ) {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final currentUser = appContext.currentUser;
    final ledMemberIds = _ledMemberIds(appContext);
    final cacheKey = Object.hash(
      appContext.usersEpoch,
      appContext.sessionEpoch,
      appContext.catalogsEpoch,
      identityHashCode(allUsers),
      _locationFilter,
      _servingOnly,
      _placeholdersOnly,
      _showInactive,
      _sortMode,
      _searchQuery,
      _hashIds(_selectedTagIDs),
      _hashIds(_selectedRoles.map((role) => role.name)),
      _hashIds(ledMemberIds),
    );
    final cached = _filteredUsersCache;
    if (cached != null && cacheKey == _filteredUsersKey) return cached;

    Iterable<User> users = allUsers;

    // Placeholders alone uses placeholders-only visibility. Both chips leave
    // that off so serving members stay, then matchesShowFilter keeps both groups.
    final placeholdersOnlyMode = _placeholdersOnly && !_servingOnly;
    users = users.where((user) => isVisibleInVolunteerDirectory(
          user: user,
          viewer: currentUser,
          placeholdersOnly: placeholdersOnlyMode,
          showInactive: _showInactive,
          leadsCellGroupContainingUser: ledMemberIds.contains(user.id),
        ));

    if (_servingOnly || _placeholdersOnly) {
      users = users.where((user) => PeopleDirectoryQuery.matchesShowFilter(
            user: user,
            servingOnly: _servingOnly,
            placeholdersOnly: _placeholdersOnly,
            userServes: VolunteerRoleHelpers.userServes(
              user: user,
              cellGroupLeaders: cellGroupLeaders,
            ),
          ));
    }

    if (_locationFilter != VolunteerLocations.all) {
      users = users.where((user) => user.location == _locationFilter);
    }

    if (_selectedTagIDs.isNotEmpty && !placeholdersOnlyMode) {
      users = users.where((user) => UserTagHelpers.userMatchesTagFilter(
            user: user,
            selectedTagIDs: _selectedTagIDs,
          ));
    }

    if (_selectedRoles.isNotEmpty && !placeholdersOnlyMode) {
      users = users.where((user) => VolunteerRoleHelpers.userMatchesRoleFilter(
            user: user,
            selected: _selectedRoles,
            cellGroupLeaders: cellGroupLeaders,
          ));
    }

    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      users =
          users.where((user) => user.fullname.toLowerCase().contains(query));
    }

    final result = users.toList()
      ..sort((a, b) {
        return switch (_sortMode) {
          _VolunteerSortMode.surname =>
            UserTagHelpers.compareUsersBySurname(a, b),
          _VolunteerSortMode.tags => UserTagHelpers.compareUsersByPrimaryTag(
              a,
              b,
              allTags,
              visibleToGuestsOnly: appContext.isCurrentUserGuest,
            ),
        };
      });
    _filteredUsersKey = cacheKey;
    _filteredUsersCache = result;
    return result;
  }

  int _hashIds(Iterable<String> ids) {
    final sorted = ids.toList()..sort();
    return Object.hashAll(sorted);
  }

  String _personLocationLine(User user, AppLocalizations l10n) {
    if (user.isProfileArchived) {
      return '${l10n.volunteersStatusArchived} · ${user.location}';
    }
    if (user.isProfileHidden) {
      return '${l10n.volunteersStatusHidden} · ${user.location}';
    }
    if (user.isPlaceholder) {
      return '${l10n.volunteersPlaceholderBadge} · ${user.location}';
    }
    return user.location;
  }

  String _pageTitle(AppLocalizations l10n) {
    if (_locationFilter == VolunteerLocations.all) {
      return l10n.volunteersTitle;
    }
    return l10n.volunteersTitleLocation(_locationFilter);
  }

  String _emptyMessage(AppLocalizations l10n) {
    if (_searchQuery.isNotEmpty) {
      return l10n.volunteersEmptySearch(_searchQuery);
    }
    if (_placeholdersOnly && _servingOnly) {
      return l10n.volunteersEmptyServingAndPlaceholders;
    }
    if (_placeholdersOnly) {
      return l10n.volunteersEmptyPlaceholders;
    }
    if (_selectedRoles.isNotEmpty) {
      return l10n.volunteersEmptyRoles;
    }
    if (_selectedTagIDs.isNotEmpty) {
      return l10n.volunteersEmptyTags;
    }
    if (_servingOnly && _locationFilter != VolunteerLocations.all) {
      return l10n.volunteersEmptyServingLocation(_locationFilter);
    }
    if (_servingOnly) {
      return l10n.volunteersEmptyServing;
    }
    if (_locationFilter != VolunteerLocations.all) {
      return l10n.volunteersEmptyLocation(_locationFilter);
    }
    return l10n.volunteersEmpty;
  }

  void _addUserClick() {
    Navigator.push(context,
        MaterialPageRoute(builder: (_) => const RegisterUserPage())).then((_) {
      if (mounted) setState(() {});
    });
  }

  void _onUserTap(final User selectedUser) {
    AppLinks.openPerson(
      context,
      id: selectedUser.id,
      extra: selectedUser,
    );
  }

  Future<void> _navigateToEditUser(final User selectedUser) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EditUserPage(user: selectedUser),
      ),
    );

    if (result == true && mounted) {
      setState(() {});
    }
  }
}
