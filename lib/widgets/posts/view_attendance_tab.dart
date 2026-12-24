import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
import '../../firebase/db_managers/event_db_manager.dart';
import '../../firebase/messaging_manager.dart';
import '../../models/event/event_attendance.dart';
import '../../models/user.dart';
import '../../pages/personal/guest_registration_page.dart';
import '../../pages/personal/select_users_page.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/attendance_list_preview.dart';
import '../../utility/attendance_name_order.dart';
import '../../utility/attendance_newcomer.dart';
import '../../utility/cell_group_roster_helpers.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/event_context.dart';
import '../../utility/notifications/notification_topics.dart';
import '../../utility/person_display_name.dart';
import '../../utility/placeholder_user_permissions.dart';
import '../../utility/responsive_layout.dart';
import '../../utility/user_activity_messages.dart';
import '../../utility/user_activity_recorder.dart';
import '../../utility/users_directory.dart';
import '../../utility/users_repository.dart';
import '../catalog/colored_chip.dart';
import '../common/load_progress_body.dart';
import '../two_column_masonry.dart';
import '../user_avatar.dart';
import 'attendance_people_preview.dart';
import '../../utility/load_error_guidance.dart';

/// People tab: interested (self-serve) + expected checklist + attendees (author/contributor).
class ViewAttendanceTab extends StatefulWidget {
  const ViewAttendanceTab({
    super.key,
    required this.eventContext,
    required this.onChanged,
  });

  final EventContext eventContext;
  final VoidCallback onChanged;

  @override
  State<ViewAttendanceTab> createState() => _ViewAttendanceTabState();
}

class _ViewAttendanceTabState extends State<ViewAttendanceTab>
    with AutomaticKeepAliveClientMixin {
  static final MessagingManager _messagingManager = MessagingManager();
  static final AuthManager _authManager = AuthManager();

  bool _loading = true;
  bool _busy = false;
  Object? _loadError;
  bool _expectedExpanded = false;
  bool _attendeesExpanded = false;
  List<AttendanceSeriesPost> _earlierSeries = const [];
  int _seriesGeneration = 0;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _loadAttendance();
    _loadSeries();
  }

  /// Loads attendance once per post view. Tab switches remount this widget;
  /// reuse [EventContext] data so unsaved attendee edits are not wiped by a
  /// refetch with [forceReplace].
  Future<void> _loadAttendance({bool forceReload = false}) async {
    if (!forceReload && widget.eventContext.hasLoadedAttendance) {
      _fillDirectoryUsers();
      setState(() {
        _loading = false;
        _loadError = null;
      });
      return;
    }

    setState(() {
      _loading = true;
      _loadError = null;
    });

    try {
      final attendance =
          await EventSupplementalDBManager(widget.eventContext.id)
              .fetchAttendance();
      if (!mounted) return;
      widget.eventContext.setFetchedAttendance(
        attendance,
        forceReplace: !widget.eventContext.isAttendanceDirty,
      );
      _fillDirectoryUsers();
      setState(() => _loading = false);
      widget.onChanged();
    } catch (e, st) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _loadError = LoadFailure.capture(e, st);
      });
    }
  }

  void _fillDirectoryUsers() {
    if (!mounted) return;
    final appContext = Provider.of<AppContext>(context, listen: false);
    unawaited(UsersRepository().fillMissingUsers(
      app: appContext,
      ids: directoryUserIdsForPost(
        head: widget.eventContext.head,
        metadata: widget.eventContext.metadata,
        program: widget.eventContext.program,
        attendance: widget.eventContext.attendance,
      ),
    ));
  }

  /// Earlier attendance in this post's cell group, or its tags when it has
  /// no cell group. A failed lookup leaves the names unmarked.
  Future<void> _loadSeries() async {
    final generation = ++_seriesGeneration;
    try {
      final earlier = await AttendanceNewcomer.loadEarlier(
        current: widget.eventContext.head,
      );
      if (!mounted || generation != _seriesGeneration) return;
      setState(() => _earlierSeries = earlier);
    } catch (e, stack) {
      debugPrint('Attendance series lookup failed: $e\n$stack');
      if (!mounted || generation != _seriesGeneration) return;
      setState(() => _earlierSeries = const []);
    }
  }

  Map<String, AttendanceVisitMark> _visitMarks() {
    final attendance = widget.eventContext.attendance;
    if (attendance == null) return const {};
    return AttendanceNewcomer.marksFor(
      current: widget.eventContext.head,
      attendees: attendance.attendees,
      earlier: _earlierSeries,
    );
  }

  Widget? _visitBadge(
    Map<String, AttendanceVisitMark> marks,
    String? userId,
  ) {
    if (userId == null || userId.isEmpty) return null;
    final mark = marks[userId];
    if (mark == null) return null;
    return _AttendanceVisitChip(mark: mark);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final appContext = Provider.of<AppContext>(context);
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isGuest = appContext.isCurrentUserGuest;
    final isSignedIn = _authManager.isSignedIn;

    if (_loading || _loadError != null) {
      return LoadProgressBody(
        message: 'Loading attendance…',
        completedSteps: _loading ? 0 : 1,
        totalSteps: 1,
        error: _loadError,
        errorTitle: 'Could not load attendance',
        onRetry: () {
          _loadAttendance(forceReload: true);
          _loadSeries();
        },
      );
    }

    final attendance = widget.eventContext.attendance ?? EventAttendance();
    final canManage = !isGuest &&
        widget.eventContext.isUserAdminOfPost(appContext.currentUser.id);
    final isInterested =
        isSignedIn && attendance.hasInterest(_authManager.currentAuthUID);
    final hasInterested = attendance.interested.isNotEmpty;
    final expectedUserIds = AttendanceNameOrder.userIdsBySurname(
      attendance.expectedUserIds,
      appContext.userById,
    );
    final attendees = AttendanceNameOrder.attendeesBySurname(
      attendance.attendees,
      appContext.userById,
    );
    final hasExpected = expectedUserIds.isNotEmpty;
    final hasAttendees = attendees.isNotEmpty;
    final attendeeLabel =
        widget.eventContext.head.isRecent ? 'Attended' : 'Attending';
    final hasLinkedCellGroups =
        widget.eventContext.head.cellGroupIDs.isNotEmpty;
    final isWide = ResponsiveLayout.isWideScreenOf(context);

    final interestedCard = hasInterested
        ? _buildSectionCard(
            theme,
            colorScheme,
            icon: Icons.favorite_outline,
            title: 'Interested (${attendance.interestedCount})',
            child: Column(
              children: [
                for (final entry in attendance.interested.values)
                  _buildInterestedTile(
                    theme,
                    colorScheme,
                    appContext,
                    entry,
                    canManage: canManage,
                    alreadyAttending: _isAlreadyAttending(attendance, entry),
                  ),
              ],
            ),
          )
        : null;

    final expectedCard = (canManage || hasExpected)
        ? _buildSectionCard(
            theme,
            colorScheme,
            icon: Icons.checklist,
            title: 'Expected (${attendance.expectedCount})',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasExpected)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'No expected people yet. Add the usual list, then tick who attended.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  AttendancePeoplePreview(
                    names: [
                      for (final userId in expectedUserIds)
                        _displayNameForUserId(appContext, userId),
                    ],
                    overviewUsers: _usersForIds(
                      appContext,
                      expectedUserIds
                          .take(AttendanceListPreview.namePreviewCount(
                            isWide: isWide,
                          ))
                          .toList(),
                    ),
                    tiles: [
                      for (final userId in expectedUserIds)
                        _buildExpectedTile(
                          theme,
                          colorScheme,
                          appContext,
                          userId,
                          checked: attendance.hasUserAttendee(userId),
                          canManage: canManage,
                        ),
                    ],
                    isWide: isWide,
                    expanded: _expectedExpanded,
                    onToggle: () => setState(
                      () => _expectedExpanded = !_expectedExpanded,
                    ),
                    overviewDetail: _expectedOverview(
                      marked: expectedUserIds
                          .where(attendance.hasUserAttendee)
                          .length,
                      total: expectedUserIds.length,
                    ),
                  ),
                if (canManage) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: _busy ? null : _manageExpected,
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label:
                          Text(hasExpected ? 'Edit expected' : 'Add expected'),
                    ),
                  ),
                  if (hasLinkedCellGroups)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: TextButton.icon(
                        onPressed: _busy ? null : _seedExpectedFromCellGroups,
                        icon: const Icon(Icons.groups_outlined, size: 18),
                        label: const Text('Fill from cell group'),
                      ),
                    ),
                ],
              ],
            ),
          )
        : null;

    final visitMarks = _visitMarks();
    final attendeesCard = (canManage || hasAttendees)
        ? _buildSectionCard(
            theme,
            colorScheme,
            icon: Icons.groups_outlined,
            title: '$attendeeLabel (${attendance.attendeeCount})',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!hasAttendees)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Tick Expected above, or add people who came.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  )
                else
                  AttendancePeoplePreview(
                    names: [
                      for (final entry in attendees)
                        _displayNameForAttendee(appContext, entry),
                    ],
                    nameBadges: [
                      for (final entry in attendees)
                        _visitBadge(visitMarks, entry.userId),
                    ],
                    overviewUsers: _usersForAttendees(
                      appContext,
                      attendees
                          .take(AttendanceListPreview.namePreviewCount(
                              isWide: isWide))
                          .toList(),
                    ),
                    tiles: [
                      for (final entry in attendees)
                        _buildAttendeeTile(
                          theme,
                          colorScheme,
                          appContext,
                          entry,
                          canManage: canManage,
                          visitMark: entry.userId == null
                              ? null
                              : visitMarks[entry.userId!],
                        ),
                    ],
                    isWide: isWide,
                    expanded: _attendeesExpanded,
                    onToggle: () => setState(
                        () => _attendeesExpanded = !_attendeesExpanded),
                  ),
                if (canManage) ...[
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: FilledButton.tonalIcon(
                      onPressed: _busy ? null : _manageAttendees,
                      icon: const Icon(Icons.person_add_alt_1, size: 18),
                      label: Text(hasAttendees
                          ? 'Edit $attendeeLabel'
                          : 'Add attendees'),
                    ),
                  ),
                ],
              ],
            ),
          )
        : null;

    final peopleCards = <Widget>[
      if (interestedCard != null) interestedCard,
      if (expectedCard != null) expectedCard,
      if (attendeesCard != null) attendeesCard,
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        if (isSignedIn)
          _buildInterestToggle(theme, colorScheme, isInterested)
        else
          _buildGuestInterestPrompt(theme, colorScheme),
        if (peopleCards.isNotEmpty) ...[
          const SizedBox(height: 20),
          if (isWide && peopleCards.length > 1)
            TwoColumnMasonry(children: peopleCards)
          else ...[
            for (var i = 0; i < peopleCards.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              peopleCards[i],
            ],
          ],
        ],
      ],
    );
  }

  String _expectedOverview({required int marked, required int total}) {
    final markedWord = widget.eventContext.head.isRecent
        ? 'marked attended'
        : 'marked attending';
    return '$marked of $total $markedWord';
  }

  List<User> _usersForIds(AppContext appContext, List<String> userIds) {
    return [
      for (final userId in userIds)
        if (appContext.userById(userId) case final User user) user,
    ];
  }

  List<User> _usersForAttendees(
    AppContext appContext,
    List<AttendeeEntry> attendees,
  ) {
    return [
      for (final entry in attendees)
        if (entry.isUser && entry.userId != null)
          if (appContext.userById(entry.userId!) case final User user) user,
    ];
  }

  bool _isAlreadyAttending(EventAttendance attendance, InterestedEntry entry) {
    if (entry.userId != null) {
      return attendance.attendees
          .any((a) => a.isUser && a.userId == entry.userId);
    }
    return false;
  }

  Widget _buildGuestInterestPrompt(ThemeData theme, ColorScheme colorScheme) {
    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Sign in to mark interest',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'Follow updates for this post. Attendance below is visible to everyone.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const GuestRegistrationPage(),
                  ),
                );
              },
              child: const Text('Create account'),
            ),
            const SizedBox(height: 4),
            Text(
              'Already registered? Sign in from the Personal tab.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterestToggle(
      ThemeData theme, ColorScheme colorScheme, bool isInterested) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      child: SwitchListTile(
        value: isInterested,
        onChanged: _busy ? null : (value) => _toggleInterest(value),
        title: Text(
          isInterested ? 'You are interested' : 'Mark interest',
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(
          isInterested
              ? 'You’ll get updates when this post changes.'
              : 'Follow updates for this post.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colorScheme.onSurfaceVariant,
          ),
        ),
        secondary: Icon(
          isInterested ? Icons.favorite : Icons.favorite_border,
          color: colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildSectionCard(
    ThemeData theme,
    ColorScheme colorScheme, {
    required IconData icon,
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outline.withValues(alpha: 0.12)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold)),
                ),
                if (trailing != null) trailing,
              ],
            ),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildExpectedTile(
    ThemeData theme,
    ColorScheme colorScheme,
    AppContext appContext,
    String userId, {
    required bool checked,
    required bool canManage,
  }) {
    final name = _displayNameForUserId(appContext, userId);
    return CheckboxListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      value: checked,
      onChanged: canManage && !_busy
          ? (value) => _toggleExpectedChecked(userId, value ?? false)
          : null,
      secondary: _avatarForUserId(
          appContext, userId, name, colorScheme.secondaryContainer),
      title: Text(name),
      subtitle: Text(
        checked
            ? (widget.eventContext.head.isRecent ? 'Attended' : 'Attending')
            : 'Not yet',
      ),
      controlAffinity: ListTileControlAffinity.leading,
    );
  }

  Widget _buildInterestedTile(
    ThemeData theme,
    ColorScheme colorScheme,
    AppContext appContext,
    InterestedEntry entry, {
    required bool canManage,
    required bool alreadyAttending,
  }) {
    final name = _displayNameForInterested(appContext, entry);
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: _avatarForUserId(
          appContext, entry.userId, name, colorScheme.secondaryContainer),
      title: Text(name),
      subtitle: Text(
        alreadyAttending
            ? (widget.eventContext.head.isRecent
                ? 'Interested · also attended'
                : 'Interested · also attending')
            : 'Interested',
      ),
      trailing: canManage
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!alreadyAttending && _canPromote(entry, appContext))
                  IconButton(
                    tooltip: widget.eventContext.head.isRecent
                        ? 'Mark as attended'
                        : 'Mark as attending',
                    icon: const Icon(Icons.person_add_alt_1),
                    onPressed: _busy ? null : () => _promoteToAttendee(entry),
                  ),
                IconButton(
                  tooltip: 'Remove interest',
                  icon: const Icon(Icons.close),
                  onPressed: _busy ? null : () => _removeInterest(entry.authId),
                ),
              ],
            )
          : null,
    );
  }

  Widget _buildAttendeeTile(
    ThemeData theme,
    ColorScheme colorScheme,
    AppContext appContext,
    AttendeeEntry entry, {
    required bool canManage,
    AttendanceVisitMark? visitMark,
  }) {
    final name = _displayNameForAttendee(appContext, entry);
    final note = entry.isExternal && (entry.note?.isNotEmpty ?? false)
        ? entry.note
        : null;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: entry.isUser
          ? _avatarForUserId(
              appContext, entry.userId, name, colorScheme.tertiaryContainer)
          : CircleAvatar(
              backgroundColor: colorScheme.tertiaryContainer,
              child: const Icon(Icons.person_outline, size: 20),
            ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (visitMark != null) ...[
            const SizedBox(width: 8),
            _AttendanceVisitChip(mark: visitMark),
          ],
        ],
      ),
      subtitle: note == null ? null : Text(note),
      trailing: canManage
          ? IconButton(
              tooltip: 'Remove attendee',
              icon: const Icon(Icons.close),
              onPressed: _busy ? null : () => _removeAttendee(entry.id),
            )
          : null,
    );
  }

  Widget _avatarForUserId(
    AppContext appContext,
    String? userId,
    String displayName,
    Color fallbackColor,
  ) {
    if (userId != null) {
      final user = appContext.userById(userId);
      if (user != null) {
        return MyUserAvatar(user, radius: 20);
      }
    }
    return CircleAvatar(
      backgroundColor: fallbackColor,
      child: Text(_initials(displayName)),
    );
  }

  String _displayNameForUserId(AppContext appContext, String userId) {
    return PersonDisplayName.forViewer(
      storedName: null,
      user: appContext.userById(userId),
      guest: appContext.isCurrentUserGuest,
      emptyFallback: userId,
    );
  }

  String _displayNameForAttendee(AppContext appContext, AttendeeEntry entry) {
    return PersonDisplayName.forViewer(
      storedName: entry.displayName,
      user: entry.userId == null ? null : appContext.userById(entry.userId!),
      guest: appContext.isCurrentUserGuest,
      emptyFallback: entry.displayName,
    );
  }

  String _displayNameForInterested(
      AppContext appContext, InterestedEntry entry) {
    return PersonDisplayName.forViewer(
      storedName: entry.displayName,
      user: entry.userId == null ? null : appContext.userById(entry.userId!),
      guest: appContext.isCurrentUserGuest,
      emptyFallback: entry.displayName,
    );
  }

  bool _canPromote(InterestedEntry entry, AppContext appContext) {
    return _resolveUserIdForInterest(entry, appContext) != null;
  }

  String? _resolveUserIdForInterest(
      InterestedEntry entry, AppContext appContext) {
    if (entry.userId != null && entry.userId!.isNotEmpty) return entry.userId;
    for (final user in appContext.allUsers) {
      if (user.authID == entry.authId) return user.id;
    }
    return null;
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  String _resolveDisplayName(AppContext appContext) {
    if (!appContext.isCurrentUserGuest) {
      return appContext.currentUser.fullname;
    }
    final email = _authManager.currentEmailOrNull;
    if (email != null && email.contains('@')) {
      return email.split('@').first;
    }
    return 'Signed-in user';
  }

  Future<void> _toggleInterest(bool interested) async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final authId = _authManager.currentAuthUID;
    final displayName = _resolveDisplayName(appContext);
    final userId =
        appContext.isCurrentUserGuest ? null : appContext.currentUser.id;
    final topic = NotificationTopics.postTopic(widget.eventContext.id);
    final webAuthId = kIsWeb ? authId : null;

    setState(() => _busy = true);
    final ok = await DialogManager.runWithSteppedProgressDialog(
      context: context,
      title: interested ? 'Marking interest' : 'Removing interest',
      initialMessage: interested ? 'Saving interest…' : 'Removing interest…',
      action: (onProgress) async {
        const total = 2;
        onProgress(
          completed: 0,
          total: total,
          message: interested ? 'Saving interest…' : 'Removing interest…',
        );
        final updated = await EventSupplementalDBManager(widget.eventContext.id)
            .setOwnInterest(
          authId: authId,
          displayName: displayName,
          userId: userId,
          interested: interested,
        );
        widget.eventContext.setFetchedAttendance(updated);
        await UserActivityRecorder().record(
          actorUserId: userId,
          log: UserActivityMessages.updatedPostInterest,
          documentId: widget.eventContext.id,
          title: widget.eventContext.head.title,
        );

        onProgress(
          completed: 1,
          total: total,
          message: interested
              ? 'Subscribing to updates…'
              : 'Unsubscribing from updates…',
        );
        if (interested) {
          appContext.sharedPref.addPostBookmark(widget.eventContext.id);
          await _messagingManager.subscribeToTopic(topic, authId: webAuthId);
        } else {
          appContext.sharedPref.removePostBookmark(widget.eventContext.id);
          await _messagingManager.unsubscribeFromTopic(topic,
              authId: webAuthId);
        }
      },
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) {
      appContext.analytics.logPostInterest(
        postId: widget.eventContext.id,
        interested: interested,
      );
      widget.onChanged();
    }
  }

  Future<void> _removeInterest(String authId) async {
    setState(() => _busy = true);
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: 'Removing…',
      action: () async {
        final actorId =
            Provider.of<AppContext>(context, listen: false).currentUser.id;
        final updated = await EventSupplementalDBManager(widget.eventContext.id)
            .removeInterestForAuthId(authId);
        widget.eventContext.setFetchedAttendance(updated);
        await UserActivityRecorder().record(
          actorUserId: actorId,
          log: UserActivityMessages.updatedPostInterest,
          documentId: widget.eventContext.id,
          title: widget.eventContext.head.title,
        );
      },
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok) widget.onChanged();
  }

  Future<void> _promoteToAttendee(InterestedEntry entry) async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final userId = _resolveUserIdForInterest(entry, appContext);
    if (userId == null) return;

    final attendance = widget.eventContext.attendance ?? EventAttendance();
    if (attendance.attendees.any((a) => a.isUser && a.userId == userId)) {
      return;
    }

    final user = appContext.userById(userId);

    final next = List<AttendeeEntry>.from(attendance.attendees)
      ..add(AttendeeEntry.user(
        userId: userId,
        displayName: user?.fullname ?? entry.displayName,
        addedBy: appContext.currentUser.id,
      ));
    _applyAttendeesLocally(next);
  }

  Future<void> _toggleExpectedChecked(String userId, bool checked) async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final attendance = widget.eventContext.attendance ?? EventAttendance();

    if (checked) {
      if (attendance.hasUserAttendee(userId)) return;
      final name = _displayNameForUserId(appContext, userId);
      final next = List<AttendeeEntry>.from(attendance.attendees)
        ..add(AttendeeEntry.user(
          userId: userId,
          displayName: name,
          addedBy: appContext.currentUser.id,
        ));
      _applyAttendeesLocally(next);
      appContext.analytics.logPostExpected(
        postId: widget.eventContext.id,
        checked: true,
      );
      return;
    }

    final next = attendance.attendees
        .where((e) => !(e.isUser && e.userId == userId))
        .toList();
    _applyAttendeesLocally(next);
    appContext.analytics.logPostExpected(
      postId: widget.eventContext.id,
      checked: false,
    );
  }

  Future<void> _removeAttendee(String id) async {
    final attendance = widget.eventContext.attendance ?? EventAttendance();
    final next = attendance.attendees.where((e) => e.id != id).toList();
    _applyAttendeesLocally(next);
    if (!mounted) return;
    Provider.of<AppContext>(context, listen: false)
        .analytics
        .logPostAttendanceRemove(widget.eventContext.id);
  }

  void _applyAttendeesLocally(List<AttendeeEntry> attendees) {
    final current = widget.eventContext.attendance ?? EventAttendance();
    final updated = EventAttendance.fromMap({
      ...current.toMutableMap(),
      'attendees': attendees.map((e) => e.toJson()).toList(),
    });
    setState(() {
      widget.eventContext.applyStaffAttendanceEdit(updated);
    });
    widget.onChanged();
  }

  void _applyExpectedLocally(List<String> expectedUserIds) {
    final current = widget.eventContext.attendance ?? EventAttendance();
    final updated = EventAttendance.fromMap({
      ...current.toMutableMap(),
      'expectedUserIds': expectedUserIds,
    });
    setState(() {
      widget.eventContext.applyStaffAttendanceEdit(updated);
    });
    widget.onChanged();
  }

  Future<void> _manageExpected() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final attendance = widget.eventContext.attendance ?? EventAttendance();
    final authorUid = widget.eventContext.metadata.authorUID;

    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectUsersPage(
          selectedUIDs: List<String>.from(attendance.expectedUserIds),
          title: 'Expected attendees',
          includeCurrentUser: true,
          includePlaceholders: true,
          allowCellGroupBulkSelect: true,
          allowCreatePlaceholder: canCreatePlaceholderUser(
            actor: appContext.currentUser,
            postAuthorUid: authorUid,
          ),
          postIdForPlaceholderCreate: widget.eventContext.id,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final previous = attendance.expectedUserIds.toSet();
    final next = result.toSet();
    if (previous.length == next.length && previous.containsAll(next)) return;

    _applyExpectedLocally(result);
  }

  Future<void> _seedExpectedFromCellGroups() async {
    final cgIds = widget.eventContext.head.cellGroupIDs;
    if (cgIds.isEmpty) return;

    setState(() => _busy = true);
    List<String>? seededIds;
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: 'Filling from cell group…',
      action: () async {
        final ids = <String>{
          ...?(widget.eventContext.attendance?.expectedUserIds),
        };
        ids.addAll(
          await CellGroupRosterHelpers.fetchActiveLinkedUserIds(cgIds),
        );
        seededIds = ids.toList();
      },
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok && seededIds != null) {
      _applyExpectedLocally(seededIds!);
    }
  }

  Future<void> _manageAttendees() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final attendance = widget.eventContext.attendance ?? EventAttendance();
    final selected = attendance.attendees
        .where((e) => e.isUser && e.userId != null)
        .map((e) => e.userId!)
        .toList();

    final authorUid = widget.eventContext.metadata.authorUID;
    final result = await Navigator.push<List<String>>(
      context,
      MaterialPageRoute(
        builder: (_) => SelectUsersPage(
          selectedUIDs: selected,
          title: 'Select attendees',
          includeCurrentUser: true,
          includePlaceholders: true,
          allowCreatePlaceholder: canCreatePlaceholderUser(
            actor: appContext.currentUser,
            postAuthorUid: authorUid,
          ),
          postIdForPlaceholderCreate: widget.eventContext.id,
        ),
      ),
    );
    if (result == null || !mounted) return;

    final byId = {
      for (final e
          in attendance.attendees.where((e) => e.isUser && e.userId != null))
        e.userId!: e,
    };
    // Preserve legacy free-text guests until removed individually.
    final externals = attendance.attendees.where((e) => e.isExternal).toList();
    final next = <AttendeeEntry>[...externals];

    for (final uid in result) {
      if (byId.containsKey(uid)) {
        next.add(byId[uid]!);
        continue;
      }
      final user = appContext.userById(uid);
      next.add(AttendeeEntry.user(
        userId: uid,
        displayName: user?.fullname ?? uid,
        addedBy: appContext.currentUser.id,
      ));
    }

    _applyAttendeesLocally(next);
  }
}

class _AttendanceVisitChip extends StatelessWidget {
  const _AttendanceVisitChip({required this.mark});

  final AttendanceVisitMark mark;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final first = mark == AttendanceVisitMark.first;
    return ColoredChip(
      label: first ? l10n.attendanceVisitNew : l10n.attendanceVisitReturning,
      color: first ? colorScheme.primary : colorScheme.tertiary,
      selected: first,
      dense: true,
    );
  }
}
