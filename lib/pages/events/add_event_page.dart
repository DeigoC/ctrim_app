import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/event_db_manager.dart';
import '../../firebase/db_managers/user_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/event/event_head.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/notifications/broadcast_audience.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/event_context.dart';
import '../../utility/network_image_helper.dart';
import '../../utility/notifications/notification_token_resolver.dart';
import '../../utility/post_draft_review.dart';
import '../../utility/post_title_attendees.dart';
import '../../utility/responsive_layout.dart';
import '../../widgets/common/action_sheet.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/posts/add_header_meta_tab_body.dart';
import '../../widgets/posts/post_save_review_sheet.dart';
import '../../widgets/posts/view_all_programs.dart';
import '../../widgets/posts/view_event_media_tab.dart';
import '../../widgets/posts/view_post_body.dart';
import 'arrange_schedule_page.dart';
import 'edit_program_role_page.dart';
import 'edit_body_page.dart';
import 'edit_gallery_page.dart';

class AddEventPage extends StatefulWidget {
  const AddEventPage({
    super.key,
    required this.eventContext,
    this.popParentRouteOnSave = true,
  });
  final EventContext eventContext;

  /// Also closes the route under this page after a successful save when the
  /// new post is opened by popping. Permalink create sets this false and
  /// opens `/post/:id` instead.
  final bool popParentRouteOnSave;

  @override
  State<AddEventPage> createState() => _AddEventPageState();
}

class _AddEventPageState extends State<AddEventPage>
    with SingleTickerProviderStateMixin {
  // * Required variables
  late final AppContext _appContext;
  late final TabController _tabController;
  late final TextEditingController _tecTitle, _tecSubtitle;
  late final String _defaultTitle;
  final NotificationTokenResolver _tokenResolver = NotificationTokenResolver();
  final CloudFunctionManager _cloudFunctionManager = CloudFunctionManager();
  final EventHeadDBManager _headDBManager = EventHeadDBManager();
  final UserDBManager _userDBManager = UserDBManager();

  bool _canSave = false;
  bool _allowPop = false;
  String? _createdPostId;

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
    _defaultTitle = widget.eventContext.head.title.trim();
    _tecTitle = TextEditingController(text: widget.eventContext.head.title);
    _tecSubtitle =
        TextEditingController(text: widget.eventContext.head.subtitle);
    // Template-mapped drafts already have title/subtitle/body; evaluate once so
    // Save appears without requiring an extra field edit.
    _canSave = _okToSave();
    super.initState();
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
    final l10n = AppLocalizations.of(context)!;
    final double webHorizontalPadding = ResponsiveLayout.horizontalGutter(
        MediaQuery.sizeOf(context).width,
        narrowPadding: 0);

    return PopScope(
      canPop: _allowPop,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _allowPop) return;
        final shouldPop = await _onWillPop();
        if (shouldPop && mounted) {
          _popRouteAfterAllowing();
        }
      },
      child: Scaffold(
          floatingActionButtonAnimator: FloatingActionButtonAnimator.scaling,
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          floatingActionButton: _canSave
              ? SizedBox(
                  width: MediaQuery.of(context).size.width * 0.7,
                  child: FloatingActionButton.extended(
                      onPressed: _onSaveClick,
                      label: Text(l10n.postDraftSaveNew),
                      icon: const Icon(Icons.save)),
                )
              : null,
          body: NestedScrollView(
              headerSliverBuilder: (_, __) =>
                  _buildHeaderSliver(webHorizontalPadding),
              body: Padding(
                padding: EdgeInsets.symmetric(horizontal: webHorizontalPadding),
                child: _buildTabBody(),
              ))),
    );
  }

  List<Widget> _buildHeaderSliver(final double horizontalPadding) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    return [
      SliverAppBar(
        leading: PermalinkAppBarLeading.homeOrNull(
          context,
          onLeave: _confirmLeaveToHome,
        ),
        expandedHeight: MediaQuery.of(context).size.height * 0.33,
        flexibleSpace: FlexibleSpaceBar(background: _buildAppBarBackground()),
        actions: [
          FilledButton.tonalIcon(
            onPressed: () => _showSettings(),
            icon: const Icon(Icons.edit, size: 18),
            label: Text(l10n.postDraftEdit),
            style: FilledButton.styleFrom(
              backgroundColor:
                  colorScheme.primaryContainer.withValues(alpha: 0.8),
              foregroundColor: colorScheme.onPrimaryContainer,
            ),
          ),
          const SizedBox(width: 8)
        ],
      ),
      SliverPadding(
          padding: EdgeInsets.symmetric(
              vertical: 8.0, horizontal: horizontalPadding),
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
                Tab(icon: const Icon(Icons.note), text: l10n.postDraftTabInfo),
                Tab(
                    icon: const Icon(Icons.calendar_today),
                    text: l10n.postDraftTabSchedule),
                Tab(
                    icon: const Icon(Icons.photo_album),
                    text: l10n.postDraftTabMedia)
              ],
            )
          ])))
    ];
  }

  Widget? _buildAppBarBackground() {
    // * If there are no images, we should just remove the expanded height
    if (widget.eventContext.head.getKeyGraphic() == null) {
      return null;
    }
    return Stack(
      alignment: Alignment.bottomRight,
      children: [
        Positioned.fill(
            child: Image.network(
                NetworkImageHelper.getImageUrl(
                    widget.eventContext.head.getKeyGraphic()!),
                fit: BoxFit.cover))
      ],
    );
  }

  Widget _buildTabBody() {
    return TabBarView(controller: _tabController, children: [
      AddEventHeadMeta(
        tecTitle: _tecTitle,
        tecSubtitle: _tecSubtitle,
        onRequiredFieldChange: _onRequiredFieldTextChange,
        eventContext: widget.eventContext,
        showPastAttendancePicker: true,
        showWhenWhereRow: true,
      ),
      ViewPostBody(
          eventContext: widget.eventContext,
          updateBody: () => _updateBody(),
          currentUID: _appContext.currentUser.id),
      ViewAllPrograms(
          key: ValueKey(widget.eventContext.program.scheduleLayoutSignature),
          eventContext: widget.eventContext,
          onProgramChanged: () => _updateBody(),
          isAddingPost: true),
      ViewEventMediaTab(
          eventContext: widget.eventContext,
          currentUID: _appContext.currentUser.id)
    ]);
  }

  // * Logic

  void _updateBody() {
    setState(() {});
    _onRequiredFieldTextChange('');
  }

  void _onRequiredFieldTextChange(final String newText) {
    // Always rebuild so the AppBar key graphic updates when the cover or
    // lead-speaker portrait changes (not only when save eligibility flips).
    setState(() {
      _canSave = _okToSave();
    });
  }

  // the core requirements of a post - title, subtitle, an update to the body
  bool _okToSave() {
    if (_tecTitle.text.trim().isEmpty || _tecSubtitle.text.trim().isEmpty) {
      return false;
    }

    if (widget.eventContext.isBodyUntouched) {
      return false;
    }
    return true;
  }

  /// Cell-group drafts keep a template title and gain attendee names on save.
  /// A title the organiser has edited is left as written.
  String _titleToSave() {
    final pastMeeting = widget.eventContext.head.isRecent;
    return PostTitleAttendees.resolveNewCellGroupTitle(
      title: _tecTitle.text,
      defaultTitle: _defaultTitle,
      linkedToCellGroup: widget.eventContext.head.cellGroupIDs.isNotEmpty,
      shortenedNames: pastMeeting
          ? PostTitleAttendees.shortenedNames(
              widget.eventContext.draftAttendees,
              _appContext.userById,
            )
          : const [],
    );
  }

  void _onSaveClick() async {
    final title = _titleToSave();
    final confirmed = await _confirmSave(title);
    if (!confirmed || !mounted) return;
    _tecTitle.text = title;

    final l10n = AppLocalizations.of(context)!;
    final saved = await DialogManager.runWithSteppedProgressDialog(
      context: context,
      title: l10n.postDraftUploadingTitle,
      initialMessage: l10n.postDraftCreating,
      errorTitle: l10n.postDraftUploadFailed,
      action: (onProgress) => _savePost(onProgress),
    );
    if (!mounted || !saved) return;
    final createdId = _createdPostId;
    if (createdId != null && GoRouter.maybeOf(context) != null) {
      AppLinks.openCreatedPost(context, createdId);
      return;
    }
    Navigator.of(context).pop();
    if (widget.popParentRouteOnSave) {
      Navigator.of(context).pop();
    }
  }

  Future<bool> _confirmLeaveToHome() async {
    if (_allowPop) return true;
    return _onWillPop();
  }

  Future<bool> _confirmSave(String title) async {
    final review = buildPostDraftReview(
      eventContext: widget.eventContext,
      title: title,
      subtitle: _tecSubtitle.text.trim(),
      allTags: _appContext.allPostTags,
      l10n: AppLocalizations.of(context)!,
    );
    if (!mounted) return false;

    return showPostSaveReviewSheet(
      context: context,
      review: review,
      onNavigateToTab: (tab) {
        _tabController.animateTo(tab.index);
        setState(() {});
      },
    );
  }

  Future<void> _savePost(LoadProgressReporter onProgress) async {
    const total = 3;
    final l10n = AppLocalizations.of(context)!;
    onProgress(completed: 0, total: total, message: l10n.postDraftCreating);
    widget.eventContext.syncNotificationTopics(
      includeLocationUmbrella: BroadcastAudience.includesLocationUmbrella(
        topics: widget.eventContext.metadata.topics,
        locationName: widget.eventContext.head.location,
      ),
    );
    final newID = await widget.eventContext
        .addNewPost(
            title: _tecTitle.text.trim(),
            subtitle: _tecSubtitle.text.trim(),
            eventDate: widget.eventContext.head.eventDate,
            uid: _appContext.currentUser.id,
            location: widget.eventContext.head.location)
        .then((newID) async {
      _createdPostId = newID;
      _updateParentMetadata(newID);
      final newHead = await _headDBManager.fetchHead(newID);
      _appContext.addNewPostHead(newHead);
      _appContext.analytics.logPostCreate(newID);
      return newID;
    });

    onProgress(
        completed: 1, total: total, message: l10n.postDraftUpdatingInvolvement);
    // notify all that needs this
    _updateAllUserPostInvolvement(newID);
    _notifyContributorAdditions(newID);

    // My Schedule denorm — only when someone would land on the schedule (Q2-B).
    if (widget.eventContext.needsInitialScheduleRoleSync) {
      unawaited(_cloudFunctionManager.syncUserRolesForPost(postId: newID));
    }

    onProgress(
        completed: 2,
        total: total,
        message: l10n.postDraftSendingNotifications);
    if (widget.eventContext.notifyScheduledMembers) {
      debugPrint('---- NOTIFYING SCHEDULED MEMBERS ----');
      _notifyProgramRoleAddtitions(newID);
    }

    if (widget.eventContext.notifyBroadcast) {
      debugPrint('---- NOTIFYING BROADCAST TOPICS ----');
      final topics = BroadcastAudience.resolveFromPost(
        location: widget.eventContext.head.location,
        includeLocationUmbrella: BroadcastAudience.includesLocationUmbrella(
          topics: widget.eventContext.metadata.topics,
          locationName: widget.eventContext.head.location,
        ),
      );
      for (final String topic in topics) {
        _notifyOfNewPost(newID, topic);
      }
    }
  }

  void _updateParentMetadata(final String thisPostID) async {
    final String? parentID = widget.eventContext.metadata.parentID;

    if (parentID != null) {
      final EventSupplementalDBManager dbManager =
          EventSupplementalDBManager(parentID);
      debugPrint('updating parent post metadata');

      // update parent metadata
      final metadata = await dbManager.fetchMetadata();
      metadata.childrenPostIDs.add(thisPostID);
      dbManager.updateMetadata(metadata);
      _appContext.setMetadata(parentID, metadata);

      // add parent log
      dbManager.addLogEntry(
          logMessage: "Created related post: '${_tecTitle.text.trim()}'",
          uid: _appContext.currentUser.id,
          ts: DateTime.now());

      // update the parent's recent date
      EventHead parentHead;
      if (_appContext.eventHeads.any((e) => e.id == parentID)) {
        parentHead = _appContext.headById(parentID)!;
      } else {
        parentHead = await _headDBManager.fetchHead(parentID);
      }

      if (parentHead.recentDate.second == 59) {
        parentHead.setRecentDate(
            parentHead.recentDate.add(const Duration(seconds: -58)));
      } else {
        parentHead.setRecentDate(
            parentHead.recentDate.add(const Duration(seconds: 1)));
      }
      _headDBManager.updateHead(parentHead);
      _appContext.addOrUpdatePostHead(parentHead);
    }
  }

  void _notifyOfNewPost(final String newID, final String topic) async {
    _cloudFunctionManager.sendToTopic(
        topic: topic,
        title: _tecTitle.text.trim(),
        body: _tecSubtitle.text.trim(),
        data: {'PostID': newID},
        iOSImage: widget.eventContext.head.getKeyGraphic(),
        androidImage: widget.eventContext.head.getKeyGraphic());
  }

  Future<void> _notifyContributorAdditions(final String newID) async {
    const String title = "Contributor update";
    final String body =
        "You can modify aspects of the post: '${_tecTitle.text.trim()}'";
    final List<String> allTokens = List<String>.empty(growable: true);

    for (final String thisUID in widget.eventContext.contributorAdditionUIDs) {
      if (!_appContext.haveTokensForUserID(thisUID)) {
        final authID = _appContext.authIdByUserId(thisUID);
        if (authID == null || authID.isEmpty) continue;
        final List<String> tokens =
            await _tokenResolver.resolveForAuthID(authID);
        _appContext.addTokensToUserID(thisUID, tokens);
      }

      allTokens.addAll(_appContext.getTokensFromUserID(thisUID));
    }

    if (allTokens.isNotEmpty) {
      _cloudFunctionManager.sendMessageToSelectedTokens(
          tokens: allTokens,
          title: title,
          body: body,
          data: {'PostID': newID},
          androidImage: widget.eventContext.head.getKeyGraphic(),
          iOSImage: widget.eventContext.head.getKeyGraphic());
    }
  }

  Future<void> _notifyProgramRoleAddtitions(final String newPostID) async {
    final String currentUserName = _appContext.currentUser.forname;
    final String currentUID = _appContext.currentUser.id;
    final String title = "📣 $currentUserName has assigned you to a task!";

    for (final additionEntry in widget.eventContext.roleAdditions.entries) {
      final roleEntry = widget.eventContext.program.roles
          .firstWhere((e) => e['id'] == additionEntry.key);
      final String body =
          "'${roleEntry['title']!}' for ${_tecTitle.text.trim()}";

      final List<String> tokens = [];
      for (final thisUID in additionEntry.value) {
        if (thisUID != currentUID) {
          if (!_appContext.haveTokensForUserID(thisUID)) {
            final authID = _appContext.authIdByUserId(thisUID);
            if (authID == null || authID.isEmpty) continue;
            final List<String> fetchedTokens =
                await _tokenResolver.resolveForAuthID(authID);
            _appContext.addTokensToUserID(thisUID, fetchedTokens);
          }

          tokens.addAll(_appContext.getTokensFromUserID(thisUID));
        }
      }
      _cloudFunctionManager.sendMessageToSelectedTokens(
          tokens: tokens,
          title: title,
          body: body,
          data: {'PostID': newPostID});
    }
  }

  Future<void> _updateAllUserPostInvolvement(final String newPostID) async {
    // first up, the author
    await _userDBManager.addPostToUser(
        _appContext.currentUser.id, newPostID, 'author');

    // then all the contributors
    for (final String contributorID
        in widget.eventContext.contributorAdditionUIDs) {
      await _userDBManager.addPostToUser(
          contributorID, newPostID, 'contributor');
    }
  }

  Future<bool> _onWillPop() async {
    final bool confirmation =
        await DialogManager.discardChanges(context: context);
    if (confirmation) {
      // reset all supplemental parts - media, program, body, head, metadata
      // logs should remain untouched at this point
    }

    return confirmation;
  }

  void _showSettings() {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final hasDate = widget.eventContext.head.eventDate != null;
    final hasSchedule = widget.eventContext.program.roles.isNotEmpty;

    showModalBottomSheet(
      showDragHandle: true,
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
            topLeft: Radius.circular(28), topRight: Radius.circular(28)),
      ),
      builder: (_) => ActionSheetShell(
        icon: Icons.edit_note,
        title: l10n.postDraftEditSheetTitle,
        subtitle: l10n.postDraftEditSheetSubtitle,
        children: [
          ActionSheetSectionLabel(l10n.postEditContentSection),
          ActionSheetOptionGrid(
            children: [
              ActionSheetOption(
                icon: Icons.article_outlined,
                color: colorScheme.primary,
                title: l10n.postEditAboutTitle,
                subtitle: l10n.postEditAboutSubtitle,
                onTap: _onEditBodyClick,
              ),
              ActionSheetOption(
                icon: Icons.photo_library_outlined,
                color: colorScheme.primary,
                title: l10n.postEditMediaTitle,
                subtitle: l10n.postEditMediaSubtitle,
                onTap: _onEditMediaTap,
              ),
            ],
          ),
          if (hasDate) ...[
            ActionSheetSectionLabel(l10n.postEditScheduleTitle),
            ActionSheetOptionGrid(
              children: [
                ActionSheetOption(
                  icon: Icons.event,
                  color: colorScheme.primary,
                  title: l10n.postEditAddScheduleTitle,
                  subtitle: l10n.postEditAddScheduleSubtitle,
                  onTap: _onAddScheduleItem,
                ),
                if (hasSchedule)
                  ActionSheetOption(
                    icon: Icons.swap_vert,
                    color: colorScheme.primary,
                    title: l10n.scheduleArrangeTitle,
                    subtitle: l10n.scheduleArrangeSubtitle,
                    onTap: _onArrangeSchedule,
                  ),
              ],
            ),
          ],
        ],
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
      setState(() {
        _onRequiredFieldTextChange('');
      });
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
    }).then((_) {});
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
      _tabController.animateTo(PostDraftReviewTab.schedule.index);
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
    });
  }
}
