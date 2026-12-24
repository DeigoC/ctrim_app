import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../firebase/auth_manager.dart';
import '../../firebase/db_managers/event_db_manager.dart';
import '../../firebase/messaging_manager.dart';
import '../../models/event/event_head.dart';
import '../../models/event/event_log.dart';
import '../../models/event/lead_speaker.dart';
import '../../models/post_template.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/event_context.dart';
import '../../utility/notifications/notification_topics.dart';
import '../../utility/post_template_mapper.dart';
import '../../utility/related_post_create_return.dart';
import '../../utility/users_directory.dart';
import '../../utility/users_repository.dart';
import '../../widgets/media/cached_image_widget.dart';
import '../../widgets/posts/event_log_dialog.dart';
import '../../widgets/posts/lead_speaker_field.dart';
import '../../widgets/posts/post_edit_sheet.dart';
import '../../widgets/posts/post_share_sheet.dart';
import '../../widgets/posts/post_metadata_section.dart';
import '../../widgets/posts/view_attendance_tab.dart';
import '../../widgets/posts/view_event_media_tab.dart';
import '../../widgets/posts/view_post_body.dart';
import '../../widgets/posts/view_all_programs.dart';
import '../../widgets/posts/view_related_posts_tab.dart';
import 'arrange_schedule_page.dart';
import 'edit_program_role_page.dart';
import 'edit_body_page.dart';
import 'edit_gallery_page.dart';
import 'edit_title_subtitle_page.dart';
import 'post_templates/select_post_template_page.dart';
import 'select_expected_attendance_preset_page.dart';
import 'select_schedule_preset_page.dart';
import 'send_broadcast_notification_page.dart';
import 'view_meta_logs_page.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/responsive_layout.dart';
import '../../widgets/common/copy_permalink_button.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/common/permalink_role_gate.dart';
import 'view_event_local_store.dart';
import 'view_event_notify_helpers.dart';
import 'view_event_remote_load.dart';

class ViewEventPage extends StatefulWidget {
  const ViewEventPage({
    super.key,
    required this.eventHead,
    required this.analyticsSource,
    this.editPermalink = false,
  });
  final EventHead eventHead;

  /// `in_app` when the route extra was an [EventHead]; otherwise `link`.
  final String analyticsSource;

  /// True on `/post/:id/edit`. After load, only the author or a contributor
  /// stays. Save returns to `/post/:id`.
  final bool editPermalink;

  /// When true, Save skips the network dialog and treats the edit as saved.
  /// Widget tests use this to cover after-save navigation.
  @visibleForTesting
  static bool debugCompleteSaveWithoutNetwork = false;

  @override
  State<ViewEventPage> createState() => _ViewEventPageState();
}

class _ViewEventPageState extends State<ViewEventPage>
    with SingleTickerProviderStateMixin {
  static final MessagingManager _messagingManager = MessagingManager();

  late final TabController _tabController;
  late final EventContext _eventContext;
  late List<Map<String, dynamic>> _originalHeadMedia;
  late String _originalTitle, _originalSubtitle;
  late final String _currentUID;
  late DateTime? _originalEventDate;
  late List<LeadSpeakerSnapshot> _originalLeadSpeakers;
  late int _originalAttendeeCount;

  final List<Widget> _appBarTabs = [
    const Tab(icon: Icon(Icons.info_outline), text: 'About'),
  ];

  bool _haveFetchedPost = false;
  bool _editDenied = false;
  bool _openedEditSheet = false;

  /// NestedScrollView lays its header out too late for the push flight.
  /// Keep a plain scroll view until that animation has finished.
  bool _openFlightDone = false;
  Animation<double>? _routeAnimation;
  bool _allowPop = false;
  bool _showPeopleTab = false;
  bool _showScheduleTab = false;
  bool _showMediaTab = false;
  bool _showRelatedTab = false;
  Object? _loadError;
  String _loadStatusMessage = 'Checking saved copy…';
  int _loadCompletedSteps = 0;
  int _loadTotalSteps = 1;

  /// Completes when the deferred activity-log fetch finishes (or null if unused).
  Future<void>? _logsLoadFuture;

  final GlobalKey _shareButtonKey = GlobalKey();

  int _aboutTabIndex = 0;
  int? _peopleTabIndex;
  int? _scheduleTabIndex;
  int? _mediaTabIndex;

  void _popRouteAfterAllowing() {
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  /// A shared link has no page underneath. Confirm before leaving unsaved edits.
  Future<bool> _confirmLeaveToHome() async {
    if (!_canSaveEditing) return true;
    return DialogManager.discardChanges(context: context);
  }

  @override
  void initState() {
    Provider.of<AppContext>(context, listen: false).analytics.logPost(
          postId: widget.eventHead.id,
          source: widget.analyticsSource,
        );
    _currentUID =
        Provider.of<AppContext>(context, listen: false).currentUser.id;

    _captureOriginalHeadState();

    super.initState();
    _loadPost();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (identical(animation, _routeAnimation)) return;
    _routeAnimation?.removeStatusListener(_onRouteAnimation);
    _routeAnimation = animation;
    if (animation == null || animation.status == AnimationStatus.completed) {
      _openFlightDone = true;
      return;
    }
    animation.addStatusListener(_onRouteAnimation);
  }

  void _onRouteAnimation(AnimationStatus status) {
    if (status != AnimationStatus.completed || _openFlightDone || !mounted) {
      return;
    }
    setState(() => _openFlightDone = true);
  }

  /// Deep-copies current head fields so discard-on-exit can restore last saved state.
  void _captureOriginalHeadState() {
    _originalHeadMedia = widget.eventHead.media
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
    _originalTitle = widget.eventHead.title;
    _originalSubtitle = widget.eventHead.subtitle;
    _originalEventDate = widget.eventHead.eventDate;
    _originalLeadSpeakers =
        List<LeadSpeakerSnapshot>.from(widget.eventHead.leadSpeakers);
    _originalAttendeeCount = widget.eventHead.attendeeCount;
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteAnimation);
    if (_haveFetchedPost) {
      _tabController.dispose();
    }

    // Discard unsaved in-memory edits on the shared AppContext head when leaving.
    // After a successful save, [_captureOriginalHeadState] is refreshed so this
    // reverts to the last saved Media/title — not the values from page open.
    if (_canSaveEditing) {
      widget.eventHead.resetMediaWithOriginal(_originalHeadMedia);
      widget.eventHead.setTitle(_originalTitle);
      widget.eventHead.setSubtitle(_originalSubtitle);
      widget.eventHead.setEventDate(_originalEventDate);
      widget.eventHead.setLeadSpeakers(_originalLeadSpeakers);
      widget.eventHead.setAttendeeCount(_originalAttendeeCount);
      if (_haveFetchedPost) {
        _eventContext.metadata.setLeadSpeakerUIDs(
          _originalLeadSpeakers.map((speaker) => speaker.uid).toList(),
        );
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_editDenied) {
      final l10n = AppLocalizations.of(context)!;
      return PermalinkRoleGate(
        pageTitle: l10n.editPostPageTitle,
        allow: (_) => false,
        deniedMessage: l10n.permalinkEditPostDenied,
        builder: (_) => const SizedBox.shrink(),
      );
    }
    return PopScope(
      canPop: _allowPop || !_canSaveEditing,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _allowPop || !_canSaveEditing) return;
        final shouldPop = await DialogManager.discardChanges(context: context);
        if (shouldPop && mounted) {
          _popRouteAfterAllowing();
        }
      },
      child: Scaffold(
        // A key graphic is already on the head. Paint it on the first frame so
        // the bulletin cover has a destination for the open hero flight.
        // Waiting for the supplemental fetch only leaves a hero on the way out.
        appBar: _showCoverShell
            ? null
            : AppBar(
                leading: PermalinkAppBarLeading.homeOrNull(
                  context,
                  onLeave: _confirmLeaveToHome,
                ),
                title: Text(
                  widget.eventHead.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
        body:
            _showCoverShell ? _buildBodyWithData() : _buildLoadingOrErrorBody(),
      ),
    );
  }

  /// Cover shell while the body is still loading, and the full page after.
  bool get _showCoverShell =>
      _haveFetchedPost || widget.eventHead.getKeyGraphic() != null;

  Widget _buildLoadingOrErrorBody() {
    if (_loadError != null) {
      return LoadProgressBody(
        message: '',
        completedSteps: 0,
        totalSteps: 1,
        error: _loadError,
        errorTitle: 'Something went wrong loading this post.',
        errorActionLabel: PermalinkAppBarLeading.isRootPermalink(context)
            ? AppLocalizations.of(context)!.permalinkGoHome
            : 'Close Page',
        onErrorAction: () => PermalinkAppBarLeading.leave(context),
      );
    }

    final double? progress = _loadTotalSteps > 0
        ? (_loadCompletedSteps / _loadTotalSteps).clamp(0.0, 1.0)
        : null;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              LinearProgressIndicator(value: progress),
              const SizedBox(height: 16),
              Text(
                _loadStatusMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
              if (_loadTotalSteps > 1) ...[
                const SizedBox(height: 8),
                Text(
                  '$_loadCompletedSteps of $_loadTotalSteps',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  void _updateLoadProgress({
    required int completed,
    required int total,
    required String message,
  }) {
    if (!mounted) return;
    setState(() {
      _loadCompletedSteps = completed;
      _loadTotalSteps = total;
      _loadStatusMessage = message;
    });
  }

  Future<void> _loadPost() async {
    try {
      _updateLoadProgress(
          completed: 0, total: 1, message: 'Checking saved copy…');
      final List<String> data = await readCachedPostDataIfCurrent(
        postId: widget.eventHead.id,
        recentDate: widget.eventHead.recentDate,
      );
      if (!mounted) return;

      if (data.isNotEmpty) {
        debugPrint('Using existing post data for ID: ${widget.eventHead.id}');
        _eventContext = EventContext.viewing(
            eventHead: widget.eventHead, data: data, currentUID: _currentUID);
        final needLogs = _eventContext.log.logs.isEmpty;
        _figureOutTabs();
        Provider.of<AppContext>(context, listen: false)
            .setMetadata(_eventContext.id, _eventContext.metadata);
        _checkToUnbookForContributor();
        setState(() => _haveFetchedPost = true);
        _onPostReadyForEditPermalink();
        unawaited(_fillDirectoryUsersForPost());
        // Empty LOGS in Hive (deferred fetch failed / raced) — pull from DB.
        if (needLogs) {
          _startDeferredLogFetch();
          unawaited(_cachePostWhenLogsReady());
        }
        return;
      }

      debugPrint('Fetching from DB for post ID: ${widget.eventHead.id}');
      await _fetchEssentialPostData();
      if (!mounted) return;

      Provider.of<AppContext>(context, listen: false)
          .setMetadata(_eventContext.id, _eventContext.metadata);
      _figureOutTabs();
      _checkToUnbookForContributor();
      setState(() => _haveFetchedPost = true);
      _onPostReadyForEditPermalink();
      unawaited(_fillDirectoryUsersForPost());
      unawaited(_cachePostWhenLogsReady());
    } catch (e, stack) {
      debugPrint('Something went wrong loading the post: $e\n$stack');
      if (!mounted) return;
      setState(() => _loadError = LoadFailure.capture(e, stack));
    }
  }

  /// Waits for the deferred log fetch so Change History / save cache stay complete.
  Future<void> _ensureLogsLoaded() async {
    final pending = _logsLoadFuture;
    if (pending == null) return;
    await pending;
  }

  Future<void> _fillDirectoryUsersForPost() async {
    if (!mounted) return;
    final appContext = Provider.of<AppContext>(context, listen: false);
    await UsersRepository().fillMissingUsers(
      app: appContext,
      ids: directoryUserIdsForPost(
        head: _eventContext.head,
        metadata: _eventContext.metadata,
        program: _eventContext.program,
        attendance: _eventContext.attendance,
      ),
    );
    if (mounted) setState(() {});
  }

  Future<void> _cachePostWhenLogsReady() async {
    try {
      await _ensureLogsLoaded();
      if (!mounted) return;
      await writeCachedPostData(_eventContext, trackPost: true);
    } catch (e, stack) {
      debugPrint('Could not cache post after logs load: $e\n$stack');
    }
  }

  Widget _buildBodyWithData() {
    final double webHorizontalPadding = ResponsiveLayout.horizontalGutter(
        MediaQuery.sizeOf(context).width,
        narrowPadding: 0);

    if (!_openFlightDone) {
      return CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          ..._buildHeaderSliver(webHorizontalPadding),
          if (!_haveFetchedPost)
            SliverFillRemaining(
              hasScrollBody: false,
              child: _buildLoadingOrErrorBody(),
            ),
        ],
      );
    }

    return NestedScrollView(
        clipBehavior: Clip.none,
        headerSliverBuilder: (_, __) {
          return _buildHeaderSliver(webHorizontalPadding);
        },
        body: _haveFetchedPost
            ? Padding(
                padding: EdgeInsets.symmetric(horizontal: webHorizontalPadding),
                child: _buildTabBody(),
              )
            : CustomScrollView(
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: _buildLoadingOrErrorBody(),
                  ),
                ],
              ));
  }

  List<Widget> _buildHeaderSliver(final double webHorizontalPadding) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final String? keyGraphic = widget.eventHead.getKeyGraphic();
    final header = <Widget>[
      SliverAppBar(
          key: ValueKey('post_cover_bar_${widget.eventHead.id}'),
          leading: PermalinkAppBarLeading.homeOrNull(
            context,
            onLeave: _confirmLeaveToHome,
          ),
          expandedHeight: keyGraphic != null
              ? MediaQuery.of(context).size.height * 0.33
              : null,
          flexibleSpace: FlexibleSpaceBar(background: _buildAppBarBackground()),
          backgroundColor: colorScheme.surface,
          surfaceTintColor: colorScheme.surfaceTint,
          actions: _haveFetchedPost ? _buildAppBarActions() : null),
    ];
    if (!_haveFetchedPost) {
      header.add(
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: webHorizontalPadding),
          sliver: SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 16, left: 8, right: 8),
              child: Text(
                widget.eventHead.title,
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
            ),
          ),
        ),
      );
      return header;
    }

    final List<Widget> metaChildren = [
      PostMetadataSection(
        eventContext: _eventContext,
        update: _updateWholePostBody,
        onOpenHistory: _openChangeHistory,
      ),
    ];

    if (!_canEditPost) {
      metaChildren.insert(0, _buildBookmarkButton());
    }

    header.add(
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: webHorizontalPadding),
        sliver: SliverList(
            delegate: SliverChildListDelegate([
          Padding(
              padding: const EdgeInsets.only(
                  top: 16.0, left: 8.0, right: 8.0, bottom: 8.0),
              child: _buildTitle()),
          Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: metaChildren),
          AnimatedSize(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _canSaveEditing
                ? Column(
                    children: [
                      const SizedBox(height: 8),
                      _buildUnsavedChangesBanner(theme, colorScheme),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
          const SizedBox(height: 8),
          TabBar(
              labelColor: colorScheme.primary,
              unselectedLabelColor: colorScheme.onSurfaceVariant,
              indicatorColor: colorScheme.primary,
              indicatorWeight: 3,
              controller: _tabController,
              tabs: _appBarTabs)
        ])),
      ),
    );
    return header;
  }

  Widget _buildUnsavedChangesBanner(ThemeData theme, ColorScheme colorScheme) {
    return Material(
      color: colorScheme.tertiaryContainer.withValues(alpha: 0.55),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.info_outline,
                size: 20, color: colorScheme.onTertiaryContainer),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'You have unsaved changes',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onTertiaryContainer,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            TextButton(
              onPressed: _updateClick,
              child: Text(
                'Save',
                style: TextStyle(
                    color: colorScheme.onTertiaryContainer,
                    fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBookmarkButton() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final bool bookmarked =
        appContext.sharedPref.bookmarkedPosts.contains(_eventContext.id);
    return IconButton.filled(
        onPressed: () => _bookmarkClick(appContext, bookmarked),
        icon: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) {
            return FadeTransition(
              opacity: animation,
              child: ScaleTransition(scale: animation, child: child),
            );
          },
          child: Icon(
            bookmarked ? Icons.bookmark : Icons.bookmark_border,
            key: ValueKey<bool>(bookmarked),
          ),
        ));
  }

  Widget _buildTitle() {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
        onTap: _canEditPost ? _onTitleTap : null,
        child: Text(widget.eventHead.title,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.left));
  }

  Widget? _buildAppBarBackground() {
    final String? keyGraphicSrc = widget.eventHead.getKeyGraphic();
    if (keyGraphicSrc == null) return null;

    return CachedImageWidget(
      key: ValueKey('post_cover_${widget.eventHead.id}'),
      imageUrl: keyGraphicSrc,
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      heroTag: 'post_cover_${widget.eventHead.id}',
    );
  }

  Widget _buildTabBody() {
    // Build children each rebuild so edits (e.g. About body) aren't stuck on
    // cached Widget instances that Flutter would short-circuit.
    return TabBarView(
        controller: _tabController, children: _buildBodyTabChildren());
  }

  List<Widget> _buildBodyTabChildren() {
    final tabs = <Widget>[
      ViewPostBody(
        key: ValueKey(_eventContext.encodedBody),
        eventContext: _eventContext,
        updateBody: _updateWholePostBody,
        currentUID: _currentUID,
      ),
    ];
    if (_showPeopleTab) {
      tabs.add(ViewAttendanceTab(
        eventContext: _eventContext,
        onChanged: _updateWholePostBody,
      ));
    }
    if (_showScheduleTab) {
      tabs.add(ViewAllPrograms(
        key: ValueKey(_eventContext.program.scheduleLayoutSignature),
        eventContext: _eventContext,
        onProgramChanged: _updateWholePostBody,
      ));
    }
    if (_showMediaTab) {
      tabs.add(ViewEventMediaTab(
          eventContext: _eventContext, currentUID: _currentUID));
    }
    if (_showRelatedTab) {
      tabs.add(ViewRelatedPostsTab(eventContext: _eventContext));
    }
    return tabs;
  }

  List<Widget> _buildAppBarActions() {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final actions = <Widget>[
      IconButton.filledTonal(
        key: _shareButtonKey,
        tooltip: l10n.sharePostTooltip,
        onPressed: _showShareSheet,
        icon: const Icon(Icons.share, size: 20),
        style: IconButton.styleFrom(
          backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.8),
          foregroundColor: colorScheme.onPrimaryContainer,
        ),
      ),
    ];

    if (!_canEditPost) {
      actions.add(const SizedBox(width: 4));
      return actions;
    }

    actions.add(
      CopyPermalinkButton(
        url: AppLinks.postEditUrl(widget.eventHead.id),
        iconOnly: true,
      ),
    );

    if (_canSaveEditing) {
      actions.add(
        Padding(
          padding: const EdgeInsets.only(right: 4),
          child: FilledButton.tonalIcon(
            onPressed: _updateClick,
            icon: const Icon(Icons.save, size: 18),
            label: const Text('Save'),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.tertiaryContainer,
              foregroundColor: colorScheme.onTertiaryContainer,
            ),
          ),
        ),
      );
    }

    actions.addAll([
      FilledButton.tonalIcon(
        onPressed: _onEditPressed,
        icon: const Icon(Icons.edit, size: 18),
        label: const Text('Edit'),
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.8),
          foregroundColor: colorScheme.onPrimaryContainer,
        ),
      ),
      const SizedBox(width: 8),
    ]);
    return actions;
  }

  // * Logic

  Future<void> _fetchEssentialPostData() async {
    final EventSupplementalDBManager dbManager =
        EventSupplementalDBManager(widget.eventHead.id);

    _updateLoadProgress(completed: 0, total: 1, message: 'Loading post…');
    final essentials = await fetchPostEssentialsParallel(
      media: dbManager.fetchMedia(),
      metadata: dbManager.fetchMetadata(),
      program: dbManager.fetchProgram(),
      body: dbManager.fetchBody(),
    );

    _eventContext = EventContext.viewing(
        eventHead: widget.eventHead, currentUID: _currentUID);
    _eventContext.setFetchedMedia(essentials.media);
    _eventContext.setFetchedMetadata(essentials.metadata);
    _eventContext.setFetchedProgram(essentials.program);
    _eventContext.setFetchedBody(essentials.body);
    // Placeholder so .log is safe until the background fetch finishes.
    _eventContext.setFetchedLogs(EventLog.fromMap(const {'Logs': <dynamic>[]}));
    _startDeferredLogFetch(dbManager: dbManager);
  }

  /// Background activity-log fetch for network opens and empty-cache opens.
  void _startDeferredLogFetch({EventSupplementalDBManager? dbManager}) {
    final manager =
        dbManager ?? EventSupplementalDBManager(widget.eventHead.id);
    _logsLoadFuture = () async {
      try {
        final logs = await manager.fetchLog();
        _eventContext.setFetchedLogs(logs);
      } catch (e, stack) {
        // Keep the empty placeholder; Save / About still work.
        debugPrint('Deferred post log fetch failed: $e\n$stack');
      }
    }();
  }

  Future<void> _openChangeHistory() async {
    await _ensureLogsLoaded();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ViewMetaLogsPage(eventContext: _eventContext),
      ),
    );
    if (mounted) _updateWholePostBody();
  }

  void _figureOutTabs() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final bool isAuthor =
        _eventContext.metadata.authorUID.compareTo(_currentUID) == 0;
    final bool isContributor =
        _eventContext.metadata.contributorUIDs.contains(_currentUID);
    final bool isLeader = appContext.currentUser.isLeader;

    // People tab is for everyone: guests see attendance with shortened names;
    // signed-in people can also mark interest and manage lists when allowed.
    _showPeopleTab = true;
    _showScheduleTab = _eventContext.head.eventDate != null || isAuthor;
    _showMediaTab =
        _eventContext.media.allMedia.isNotEmpty || isAuthor || isContributor;
    _showRelatedTab = _eventContext.metadata.hasChildren ||
        _eventContext.metadata.hasParent ||
        isLeader;

    _appBarTabs
      ..clear()
      ..add(const Tab(icon: Icon(Icons.info_outline), text: 'About'));

    int length = 0;
    _aboutTabIndex = length;
    length++;

    _peopleTabIndex = null;
    if (_showPeopleTab) {
      _peopleTabIndex = length;
      _appBarTabs
          .add(const Tab(icon: Icon(Icons.groups_outlined), text: 'People'));
      length++;
    }

    _scheduleTabIndex = null;
    if (_showScheduleTab) {
      _scheduleTabIndex = length;
      _appBarTabs
          .add(const Tab(icon: Icon(Icons.calendar_today), text: 'Schedule'));
      length++;
    }

    _mediaTabIndex = null;
    if (_showMediaTab) {
      _mediaTabIndex = length;
      _appBarTabs.add(const Tab(icon: Icon(Icons.photo_album), text: 'Media'));
      length++;
    }
    if (_showRelatedTab) {
      _appBarTabs
          .add(const Tab(icon: Icon(Icons.library_books), text: 'Related'));
      length++;
    }

    _tabController = TabController(length: length, vsync: this);
  }

  void _updateWholePostBody() => setState(() {});

  void _bookmarkClick(final AppContext appContext, final bool bookmarked) {
    final webAuthId = kIsWeb ? AuthManager().currentAuthUID : null;
    setState(() {
      if (bookmarked) {
        appContext.sharedPref.removePostBookmark(_eventContext.id);
        _messagingManager.unsubscribeFromTopic(_topic, authId: webAuthId);
      } else {
        appContext.sharedPref.addPostBookmark(_eventContext.id);
        _messagingManager.subscribeToTopic(_topic, authId: webAuthId);
      }
    });
    appContext.analytics.logPostBookmark(
      postId: _eventContext.id,
      added: !bookmarked,
    );
  }

  void _onTitleTap() {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                EditHeadDetailsPage(eventContext: _eventContext))).then((_) {
      setState(() {});
    });
  }

  Future<void> _updateClick() async {
    await _ensureLogsLoaded();
    if (!mounted) return;
    if (ViewEventPage.debugCompleteSaveWithoutNetwork) {
      _eventContext.resetSavingOfTheEdit();
      _captureOriginalHeadState();
      setState(() {});
    } else {
      await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => EventLogDialog(
              eventContext: _eventContext,
              originalTitle: _originalTitle,
              topic: _topic,
              updatePage: () {
                // Baseline for discard-on-exit must match what was just written to Firebase.
                _captureOriginalHeadState();
                setState(() {});
              }));
    }
    if (!mounted) return;
    if (widget.editPermalink && !_canSaveEditing) {
      AppLinks.returnToPost(context, widget.eventHead.id);
    }
  }

  void _showShareSheet() {
    final box =
        _shareButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    showPostShareSheet(
      context: context,
      eventContext: _eventContext,
      sharePositionOrigin: origin,
    );
  }

  void _onEditPressed() {
    if (!widget.editPermalink) {
      AppLinks.openPostEdit(
        context,
        id: widget.eventHead.id,
        extra: widget.eventHead,
      );
      return;
    }
    _showSettings();
  }

  void _onPostReadyForEditPermalink() {
    if (!widget.editPermalink) return;
    if (!_canEditPost) {
      setState(() => _editDenied = true);
      return;
    }
    if (_openedEditSheet) return;
    _openedEditSheet = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_editDenied) _showSettings();
    });
  }

  void _showSettings() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    showModalBottomSheet(
      showDragHandle: true,
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28), topRight: Radius.circular(28)),
      ),
      builder: (_) => PostEditSheet(
        isLeader: appContext.currentUser.isLeader,
        hasParent: _eventContext.metadata.hasParent,
        onEditAbout: _onEditBodyClick,
        onEditTitle: _onEditTitleFromSheet,
        onAddSchedule: _onAddScheduleItem,
        onArrangeSchedule: _onArrangeSchedule,
        onApplySchedulePreset: _onApplySchedulePresetFromSheet,
        onApplyExpectedAttendancePreset:
            _onApplyExpectedAttendancePresetFromSheet,
        onEditMedia: _onEditMediaClick,
        onManageContributors: _onManageContributorsFromSheet,
        onManageLeadSpeaker: _onManageLeadSpeakerFromSheet,
        onOpenPeopleTab: _onOpenPeopleTabFromSheet,
        onCreateSibling: () => _onAddPost(_eventContext.metadata.parentID!),
        onCreateChild: () => _onAddPost(_eventContext.id),
        onBulkCreate: _onBulkCreateRelatedPosts,
        onNotifyBroadcast: _notifyBroadcastClick,
        onNotifyScheduled: _notifyScheduledMembersClick,
      ),
    );
  }

  void _onEditTitleFromSheet() {
    Navigator.of(context).pop();
    _onTitleTap();
  }

  Future<void> _onManageContributorsFromSheet() async {
    Navigator.of(context).pop();
    await _ensureLogsLoaded();
    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ViewMetaLogsPage(eventContext: _eventContext)),
    ).then((_) => setState(() {}));
  }

  Future<void> _onManageLeadSpeakerFromSheet() async {
    Navigator.of(context).pop();
    final applied = await pickLeadSpeakers(
      context: context,
      eventContext: _eventContext,
    );
    if (!applied || !mounted) return;
    _eventContext.allowSavingOfTheEdit();
    setState(() {});
  }

  void _onOpenPeopleTabFromSheet() {
    Navigator.of(context).pop();
    final peopleIndex = _peopleTabIndex;
    if (peopleIndex != null) _tabController.animateTo(peopleIndex);
  }

  void _onEditBodyClick() {
    Navigator.of(context).pop();
    Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => EditBodyPage(eventContext: _eventContext)))
        .then((_) {
      setState(() {});
      _tabController.animateTo(_aboutTabIndex);
    });
  }

  void _onAddScheduleItem() {
    Navigator.of(context).pop();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) =>
                AddEventProgramPage(eventContext: _eventContext))).then((_) {
      setState(() {});
      _eventContext.program.orderProgramsByStartTime();
    });
  }

  void _onArrangeSchedule() {
    Navigator.of(context).pop();
    Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => ArrangeSchedulePage(eventContext: _eventContext),
      ),
    ).then((changed) {
      if (!mounted) return;
      setState(() {});
      final scheduleIndex = _scheduleTabIndex;
      if (scheduleIndex != null) _tabController.animateTo(scheduleIndex);
    });
  }

  Future<void> _onApplySchedulePresetFromSheet() async {
    Navigator.of(context).pop();
    final selected =
        await Navigator.push<({PostTemplate template, SchedulePreset preset})>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectSchedulePresetPage(
          preferredTitle: _eventContext.head.title,
          preferredLocation: _eventContext.head.location,
        ),
      ),
    );
    if (!mounted || selected == null) return;

    final templateTitle = selected.template.title;
    final presetName = selected.preset.name;
    final confirm = await DialogManager.showConfirmationDialog(
      context: context,
      title: 'Replace the running order?',
      content:
          'This replaces the current schedule with “$presetName” from “$templateTitle”. '
          'Start and finish times update. Attendance and expected people stay. '
          'Save the post to keep the change.',
      confirmText: 'Replace',
      icon: Icons.view_timeline_outlined,
    );
    if (!confirm || !mounted) return;

    PostTemplateMapper.applySchedulePreset(
      _eventContext,
      selected.preset,
      eventDate: _eventContext.head.eventDate,
      trackRoleDiff: true,
      applyEventWindow: _eventContext.head.eventDate != null,
    );
    Provider.of<AppContext>(context, listen: false)
        .analytics
        .logSchedulePresetApply(_eventContext.id);
    _eventContext.allowSavingOfTheEdit();
    setState(() {});
    final scheduleIndex = _scheduleTabIndex;
    if (scheduleIndex != null) _tabController.animateTo(scheduleIndex);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Schedule updated to “$presetName” — save the post to keep the change'),
      ),
    );
  }

  Future<void> _onApplyExpectedAttendancePresetFromSheet() async {
    Navigator.of(context).pop();
    final selected = await Navigator.push<
        ({PostTemplate template, ExpectedAttendancePreset preset})>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectExpectedAttendancePresetPage(
          preferredTitle: _eventContext.head.title,
          preferredLocation: _eventContext.head.location,
        ),
      ),
    );
    if (!mounted || selected == null) return;

    final templateTitle = selected.template.title;
    final presetName = selected.preset.name;
    final confirm = await DialogManager.showConfirmationDialog(
      context: context,
      title: 'Replace expected people?',
      content:
          'This replaces the expected attendance list with “$presetName” from '
          '“$templateTitle”. Interest and who has been marked as attending stay. '
          'Save the post to keep the change.',
      confirmText: 'Replace',
      icon: Icons.groups_outlined,
    );
    if (!confirm || !mounted) return;

    if (!_eventContext.hasLoadedAttendance) {
      final ok = await DialogManager.runWithProgressDialog(
        context: context,
        title: 'Loading attendance…',
        action: () async {
          final attendance = await EventSupplementalDBManager(_eventContext.id)
              .fetchAttendance();
          _eventContext.setFetchedAttendance(
            attendance,
            forceReplace: !_eventContext.isAttendanceDirty,
          );
        },
      );
      if (!ok || !mounted) return;
    }

    PostTemplateMapper.applyExpectedAttendancePreset(
      _eventContext,
      selected.preset,
      applyToLiveAttendance: true,
    );
    Provider.of<AppContext>(context, listen: false)
        .analytics
        .logExpectedAttendancePresetApply(_eventContext.id);
    setState(() {});
    final peopleIndex = _peopleTabIndex;
    if (peopleIndex != null) _tabController.animateTo(peopleIndex);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            'Expected people updated to “$presetName” — save the post to keep the change'),
      ),
    );
  }

  void _onEditMediaClick() {
    Navigator.of(context).pop();
    Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => EditGalleryPage(eventContext: _eventContext)))
        .then((_) {
      setState(() {});
      final mediaIndex = _mediaTabIndex;
      if (mediaIndex != null) {
        _tabController.animateTo(mediaIndex);
      } else {
        _tabController.animateTo(_aboutTabIndex);
      }
    });
  }

  void _onAddPost(final String parentID) {
    Navigator.of(context).pop();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SelectPostTemplatePage(
                eventContext: EventContext.adding(
                    currentUserID:
                        Provider.of<AppContext>(context, listen: false)
                            .currentUser
                            .id,
                    parentID: parentID)))).then((_) {
      // Save opens `/post/:newId` with `context.go`, which can dispose this
      // page. When it is still open, pick up the new child before a later
      // Save rewrites the whole metadata doc.
      _refreshAfterRelatedCreate();
    });
  }

  void _refreshAfterRelatedCreate() {
    if (!mounted) return;
    final cached = Provider.of<AppContext>(context, listen: false)
        .getMetadata(_eventContext.id);
    if (!RelatedPostCreateReturn.syncChildrenIfMounted(
      mounted: mounted,
      page: _eventContext.metadata,
      cached: cached,
    )) {
      return;
    }
    setState(() {});
  }

  void _onBulkCreateRelatedPosts() {
    Navigator.of(context).pop();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SelectPostTemplatePage(
                eventContext: EventContext.adding(
                    currentUserID:
                        Provider.of<AppContext>(context, listen: false)
                            .currentUser
                            .id,
                    parentID: _eventContext.id),
                bulkMode: true,
                sourcePostId: _eventContext.id,
                sourcePostParentId: _eventContext.metadata.parentID,
                sourcePostEventDate: _eventContext.head.eventDate))).then((_) {
      _refreshAfterRelatedCreate();
    });
  }

  String get _topic => NotificationTopics.postTopic(_eventContext.id);

  bool get _canEditPost =>
      _haveFetchedPost &&
      (_eventContext.isUserAuthor(_currentUID) ||
          _eventContext.isUserContributor(_currentUID));

  bool get _canSaveEditing =>
      _haveFetchedPost && _eventContext.canSaveTheEditing;

  void _checkToUnbookForContributor() {
    if (_eventContext.metadata.contributorUIDs.contains(_currentUID)) {
      debugPrint(
          'removing post from bookmarks because user is already contributor!');
      Provider.of<AppContext>(context, listen: false)
          .sharedPref
          .removePostBookmark(_eventContext.id);
    }
  }

  void _notifyBroadcastClick() {
    Navigator.of(context).pop();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            SendBroadcastNotificationPage(eventContext: _eventContext),
      ),
    );
  }

  void _notifyScheduledMembersClick() {
    Navigator.of(context).pop();
    DialogManager.showConfirmationDialog(
            context: context,
            title: 'Notify Scheduled Members',
            content:
                'This action will send a push notification to people of the schedule. Do you wish to continue?')
        .then((confirmation) {
      if (confirmation) {
        _sendRoleNotifications();
      }
    });
  }

  Future<void> _sendRoleNotifications() async {
    try {
      final result = await sendScheduledMemberRoleNotifications(
        appContext: Provider.of<AppContext>(context, listen: false),
        eventContext: _eventContext,
      );
      if (mounted) {
        DialogManager.showSnackBar(
          context: context,
          message: result.feedbackMessage,
          isError: result.combined.hasFailures && !result.combined.hasSuccess,
        );
      }
    } catch (e) {
      debugPrint('Critical error in _sendRoleNotifications: $e');
      if (mounted) {
        DialogManager.showSnackBar(
          context: context,
          message: 'Failed to send notifications: $e',
          isError: true,
        );
      }
    }
  }
}
