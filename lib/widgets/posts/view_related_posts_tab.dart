import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/event_db_manager.dart';
import '../../models/event/event_head.dart';
import '../../models/event/event_metadata.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/bulletin_listing.dart';
import '../../utility/catalog/volunteer_locations.dart';
import '../../utility/listing_motion_key.dart';
import '../../utility/event_context.dart';
import '../../utility/responsive_layout.dart';
import '../bulletin/bulletin_setting_sheet.dart';
import '../common/filter_app_bar_button.dart';
import '../common/listing_feed_fade.dart';
import '../common/load_progress_body.dart';
import '../common/showing_filter_banner.dart';
import '../two_column_masonry.dart';
import 'post_head.dart';
import '../../utility/load_error_guidance.dart';

class ViewRelatedPostsTab extends StatefulWidget {
  const ViewRelatedPostsTab({super.key, required this.eventContext});

  static const List<BulletinSort> _sortOptions = [
    BulletinSort.eventDateSoonest,
    BulletinSort.eventDateLatest,
    BulletinSort.recentDate,
  ];

  final EventContext eventContext;

  @override
  State<ViewRelatedPostsTab> createState() => _ViewRelatedPostsTabState();
}

enum RelatedPostFilter { all, parent, siblings, children }

class _RelatedEntry {
  const _RelatedEntry({required this.head, required this.relationTag});

  final EventHead head;
  final PostRelationTag relationTag;
}

class _ViewRelatedPostsTabState extends State<ViewRelatedPostsTab> {
  late final AppContext _appContext;
  final EventHeadDBManager _headDbManager = EventHeadDBManager();
  RelatedPostFilter _currentFilter = RelatedPostFilter.all;
  BulletinSort _sort = BulletinSort.eventDateSoonest;
  BulletinTimeFilter _timeFilter = BulletinTimeFilter.all;

  bool _loading = false;
  bool _loaded = false;
  Object? _loadError;
  String _statusMessage = '';
  int _completedSteps = 0;
  int _totalSteps = 1;

  @override
  void initState() {
    _appContext = Provider.of<AppContext>(context, listen: false);
    super.initState();
    if (widget.eventContext.metadata.hasParent ||
        widget.eventContext.metadata.hasChildren) {
      _loading = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _loadRelatedPosts();
      });
    } else {
      _loaded = true;
    }
  }

  BulletinListingQuery _listingQuery() {
    return BulletinListingQuery(
      sort: _sort,
      timeFilter: _timeFilter,
      locationFilter: VolunteerLocations.all,
      excludePeriodParents: false,
      defaultSort: BulletinSort.eventDateSoonest,
      now: DateTime.now(),
    );
  }

  Future<void> _loadRelatedPosts() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _loading = true;
      _loadError = null;
      _statusMessage = l10n.relatedPostsFetching;
      _completedSteps = 0;
      _totalSteps = 1;
    });

    try {
      await _fetchAllRelatedPosts();
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loaded = true;
        _completedSteps = 1;
        _statusMessage = l10n.relatedPostsDone;
      });
    } catch (e, st) {
      debugPrint('error with fetching all related posts: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = LoadFailure.capture(e, st);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    context.select((AppContext c) => c.headsEpoch);
    final query = _listingQuery();

    return MediaQuery.removePadding(
      context: context,
      removeTop: true,
      child: SafeArea(
        top: false,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (widget.eventContext.metadata.hasParent ||
              widget.eventContext.metadata.hasChildren)
            _buildFilterSection(query),
          Expanded(child: _buildBody(query)),
        ]),
      ),
    );
  }

  Widget _buildBody(BulletinListingQuery query) {
    final l10n = AppLocalizations.of(context)!;

    if (!(widget.eventContext.metadata.hasParent ||
        widget.eventContext.metadata.hasChildren)) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.library_books_outlined,
              size: 64,
              color: Theme.of(context)
                  .colorScheme
                  .onSurfaceVariant
                  .withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              l10n.relatedPostsEmpty,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
          ],
        ),
      );
    }

    if (_loading || _loadError != null || !_loaded) {
      return LoadProgressBody(
        message:
            _statusMessage.isEmpty ? l10n.relatedPostsLoading : _statusMessage,
        completedSteps: _completedSteps,
        totalSteps: _totalSteps,
        error: _loadError,
        errorTitle: l10n.relatedPostsLoadError,
        onRetry: _loadRelatedPosts,
      );
    }

    return _buildBodyWithData(query);
  }

  Widget _buildFilterSection(BulletinListingQuery query) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final l10n = AppLocalizations.of(context)!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 0),
          child: Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _buildFilterChip(
                        label: l10n.relatedPostsFilterAll,
                        icon: Icons.view_list,
                        filter: RelatedPostFilter.all,
                        colorScheme: colorScheme,
                      ),
                      if (widget.eventContext.metadata.hasParent) ...[
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: l10n.relatedPostsFilterParent,
                          icon: Icons.arrow_upward,
                          filter: RelatedPostFilter.parent,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: l10n.relatedPostsFilterSiblings,
                          icon: Icons.compare_arrows,
                          filter: RelatedPostFilter.siblings,
                          colorScheme: colorScheme,
                        ),
                      ],
                      if (widget.eventContext.metadata.hasChildren) ...[
                        const SizedBox(width: 8),
                        _buildFilterChip(
                          label: l10n.relatedPostsFilterChildren,
                          icon: Icons.arrow_downward,
                          filter: RelatedPostFilter.children,
                          colorScheme: colorScheme,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              FilterAppBarButton(
                onPressed: () => _showFilterSheet(context),
                tooltip: l10n.bulletinSortTooltip,
                icon: Icons.sort,
                active: query.showsNonDefaultBanner,
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: query.showsNonDefaultBanner
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                  child: _buildFilterIndicator(colorScheme, l10n, query),
                )
              : const SizedBox(width: double.infinity),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required IconData icon,
    required RelatedPostFilter filter,
    required ColorScheme colorScheme,
  }) {
    final bool isSelected = _currentFilter == filter;

    return FilterChip(
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
      selected: isSelected,
      onSelected: (_) {
        setState(() {
          _currentFilter = filter;
        });
      },
      selectedColor: colorScheme.primaryContainer,
      checkmarkColor: colorScheme.primary,
      backgroundColor: colorScheme.surface,
      side: BorderSide(
        color: isSelected ? colorScheme.primary : colorScheme.outline,
        width: 1,
      ),
    );
  }

  Widget _buildFilterIndicator(
    ColorScheme colorScheme,
    AppLocalizations l10n,
    BulletinListingQuery query,
  ) {
    final parts = <String>[];
    switch (query.sort) {
      case BulletinSort.eventDateSoonest:
        break;
      case BulletinSort.eventDateLatest:
        parts.add(l10n.bulletinSortLatest);
      case BulletinSort.recentDate:
        parts.add(l10n.bulletinSortRecent);
      case BulletinSort.relevancy:
        parts.add(l10n.bulletinSortRelevancy);
    }
    switch (query.timeFilter) {
      case BulletinTimeFilter.upcoming:
        parts.add(l10n.bulletinShowUpcoming);
      case BulletinTimeFilter.past:
        parts.add(l10n.bulletinShowPast);
      case BulletinTimeFilter.undated:
        parts.add(l10n.bulletinShowUndated);
      case BulletinTimeFilter.all:
        break;
    }

    final Color accent = switch (query.timeFilter) {
      BulletinTimeFilter.upcoming => colorScheme.tertiary,
      BulletinTimeFilter.past => colorScheme.secondary,
      BulletinTimeFilter.undated => colorScheme.onSurfaceVariant,
      BulletinTimeFilter.all => colorScheme.primary,
    };

    return ShowingFilterBanner(
      parts: parts,
      showingLabel: l10n.bulletinShowing,
      tooltip: l10n.bulletinClearFilters,
      accent: accent,
      icon: switch (query.timeFilter) {
        BulletinTimeFilter.upcoming => Icons.upcoming,
        BulletinTimeFilter.past => Icons.history,
        BulletinTimeFilter.undated => Icons.event_busy,
        BulletinTimeFilter.all => Icons.filter_alt,
      },
      onTap: _clearListingPrefs,
    );
  }

  Widget _buildBodyWithData(BulletinListingQuery query) {
    final l10n = AppLocalizations.of(context)!;
    final List<PostHead> relatedPosts = _getFilteredPosts(query);

    return ListingFeedFadeBox(
      motionKey: ListingMotionKey.related(
        relation: _currentFilter.name,
        sort: query.sort.name,
        time: query.timeFilter.name,
        empty: relatedPosts.isEmpty,
      ),
      child: relatedPosts.isEmpty
          ? _buildRelatedEmpty(l10n, query)
          : _buildRelatedList(relatedPosts),
    );
  }

  Widget _buildRelatedEmpty(
    AppLocalizations l10n,
    BulletinListingQuery query,
  ) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.filter_list_off,
            size: 64,
            color: Theme.of(context)
                .colorScheme
                .onSurfaceVariant
                .withValues(alpha: 0.5),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.relatedPostsEmptyCategory,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          if (query.showsNonDefaultBanner) ...[
            const SizedBox(height: 24),
            FilledButton.tonal(
              onPressed: () => _showFilterSheet(context),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.filter_alt, size: 20),
                  const SizedBox(width: 8),
                  Text(l10n.bulletinChangeFilter),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRelatedList(List<PostHead> relatedPosts) {
    return ResponsiveLayout.isWideScreenOf(context)
        ? SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
            child: TwoColumnMasonry(children: relatedPosts),
          )
        : ListView.separated(
            padding: const EdgeInsets.only(bottom: 16),
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemCount: relatedPosts.length,
            itemBuilder: (_, index) => relatedPosts[index],
          );
  }

  List<PostHead> _getFilteredPosts(BulletinListingQuery query) {
    final entries = _relationEntries()
        .where((entry) => BulletinListing.matchesFilters(entry.head, query))
        .toList(growable: false);
    if (entries.isEmpty) return const [];

    final sortedHeads = BulletinListing.sortHeads(
      entries.map((e) => e.head).toList(growable: false),
      query.sort,
      query.now,
    );
    final tagById = <String, PostRelationTag>{
      for (final entry in entries) entry.head.id: entry.relationTag,
    };

    return [
      for (final head in sortedHeads)
        PostHead(
          thisHead: head,
          relationTag: tagById[head.id],
          updatePost: () {
            setState(() {});
          },
        ),
    ];
  }

  List<_RelatedEntry> _relationEntries() {
    switch (_currentFilter) {
      case RelatedPostFilter.all:
        return [
          if (widget.eventContext.metadata.hasParent) ...[
            _parentEntry(),
            ..._siblingEntries(),
          ],
          ..._childEntries(),
        ];
      case RelatedPostFilter.parent:
        return widget.eventContext.metadata.hasParent
            ? [_parentEntry()]
            : const [];
      case RelatedPostFilter.siblings:
        return _siblingEntries();
      case RelatedPostFilter.children:
        return _childEntries();
    }
  }

  _RelatedEntry _parentEntry() {
    final parent = _appContext.eventHeads.firstWhere(
      (e) => e.id.compareTo(widget.eventContext.metadata.parentID!) == 0,
    );
    return _RelatedEntry(head: parent, relationTag: PostRelationTag.parent);
  }

  List<_RelatedEntry> _siblingEntries() {
    final siblingPostIds = _appContext
        .getMetadata(widget.eventContext.metadata.parentID!)!
        .childrenPostIDs;
    return _appContext.eventHeads
        .where((head) =>
            head.id != widget.eventContext.id &&
            siblingPostIds.contains(head.id))
        .map((head) =>
            _RelatedEntry(head: head, relationTag: PostRelationTag.sibling))
        .toList(growable: false);
  }

  List<_RelatedEntry> _childEntries() {
    return _appContext.eventHeads
        .where((head) =>
            widget.eventContext.metadata.childrenPostIDs.contains(head.id))
        .map((head) =>
            _RelatedEntry(head: head, relationTag: PostRelationTag.child))
        .toList(growable: false);
  }

  void _showFilterSheet(final BuildContext context) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      showDragHandle: true,
      isScrollControlled: true,
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(28),
          topRight: Radius.circular(28),
        ),
      ),
      builder: (_) => SafeArea(
        child: BulletinSettingSheet(
          sort: _sort,
          timeFilter: _timeFilter,
          bookmarksOnly: false,
          showBookmarksFilter: false,
          availableSorts: ViewRelatedPostsTab._sortOptions,
          availableTags: const [],
          selectedTagIDs: const {},
          locationOptions: const [VolunteerLocations.all],
          selectedLocation: VolunteerLocations.all,
          onSortChanged: (sort) => setState(() => _sort = sort),
          onTimeFilterChanged: (filter) => setState(() => _timeFilter = filter),
          onBookmarksOnlyChanged: (_) {},
          onLocationChanged: (_) {},
          onTagSelectionChanged: (_) {},
        ),
      ),
    );
  }

  void _clearListingPrefs() {
    HapticFeedback.selectionClick();
    setState(() {
      _sort = BulletinSort.eventDateSoonest;
      _timeFilter = BulletinTimeFilter.all;
    });
  }

  Future<bool> _fetchAllRelatedPosts() async {
    final String? parentID = widget.eventContext.metadata.parentID;

    if (parentID != null) {
      if (!_appContext.eventHeads.any((e) => e.id == parentID)) {
        _appContext
            .addOrUpdatePostHead(await _headDbManager.fetchHead(parentID));
      }

      // Always refresh parent metadata so siblings stay in sync after bulk creation.
      final EventSupplementalDBManager dbManager =
          EventSupplementalDBManager(parentID);
      _appContext.setMetadata(parentID, await dbManager.fetchMetadata());

      await _getSiblingPostID(_appContext.getMetadata(parentID)!);
    }

    for (final childrenID in widget.eventContext.metadata.childrenPostIDs) {
      if (!_appContext.eventHeads.any((e) => e.id == childrenID)) {
        _appContext
            .addOrUpdatePostHead(await _headDbManager.fetchHead(childrenID));
      }
    }

    return true;
  }

  Future<void> _getSiblingPostID(final EventMetadata parentMeta) async {
    for (final siblingID in parentMeta.childrenPostIDs) {
      if (!_appContext.eventHeads.any((e) => e.id == siblingID)) {
        _appContext
            .addOrUpdatePostHead(await _headDbManager.fetchHead(siblingID));
      }
    }
  }
}
