import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/devotional_db_manager.dart';
import '../../firebase/db_managers/user_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/cell_group.dart';
import '../../models/devotional_journal.dart';
import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/devotional_access.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/devotional_review.dart';
import '../../utility/load_error_guidance.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/devotionals/devotional_week_grid.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/responsive_content.dart';
import 'devotional_notes_page.dart';

@visibleForTesting
Future<Map<String, DevotionalProgress>> Function({
  required String userId,
  required Iterable<String> dates,
})? debugDevotionalReviewFetchProgress;

@visibleForTesting
Future<void> Function({String? userId, String? cellGroupId})?
    debugDevotionalReviewRefreshNoteReaders;

/// Personal list of groups, or one group's week grid.
class DevotionalReviewPage extends StatefulWidget {
  const DevotionalReviewPage({
    super.key,
    this.group,
  });

  final CellGroup? group;

  @override
  State<DevotionalReviewPage> createState() => _DevotionalReviewPageState();
}

class _DevotionalReviewPageState extends State<DevotionalReviewPage> {
  final DevotionalDBManager _db = DevotionalDBManager();
  final UserDBManager _userDb = UserDBManager();
  final CloudFunctionManager _functions = CloudFunctionManager();

  bool _loading = true;
  Object? _error;
  List<CellGroup> _groups = const [];
  List<DevotionalReviewPerson> _people = const [];
  List<String> _dates = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalReview();
      _load();
    });
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final appContext = Provider.of<AppContext>(context, listen: false);
    if (!DevotionalAccess.showsLeaderReview(
      user: appContext.currentUser,
      guest: appContext.isCurrentUserGuest,
      groups: appContext.allCellGroups,
    )) {
      setState(() {
        _loading = false;
        _groups = const [];
        _people = const [];
      });
      return;
    }
    try {
      final today = DevotionalLondonDate.todayIso();
      final dates = DevotionalReview.weekDates(today: today);
      if (widget.group == null) {
        final groups = DevotionalAccess.reviewGroups(
          viewer: appContext.currentUser,
          catalogue: appContext.allCellGroups,
        );
        if (!mounted) return;
        setState(() {
          _groups = groups;
          _dates = dates;
          _people = const [];
          _loading = false;
        });
        return;
      }

      final group = widget.group!;
      await CellGroupRosterCache.ensureLoaded([group.id]);
      final roster = CellGroupRosterCache.rosterFor(group.id);
      final ids = DevotionalReview.peopleIdsForGroup(
        group: group,
        roster: roster,
      );
      final users = await _resolveUsers(appContext, ids);
      final canRefreshNotes = appContext.currentUser.isAreaAdmin ||
          group.isLeaderUser(appContext.currentUser.id) ||
          group.isLeaderAuth(appContext.currentUser.authID);
      if (canRefreshNotes) {
        try {
          if (debugDevotionalReviewRefreshNoteReaders != null) {
            await debugDevotionalReviewRefreshNoteReaders!(
              cellGroupId: group.id,
            );
          } else {
            await _functions.refreshDevotionalNoteReaders(
              cellGroupId: group.id,
            );
          }
        } catch (e, st) {
          debugPrint('Devotional note-reader refresh failed: $e\n$st');
        }
      }

      final people = <DevotionalReviewPerson>[];
      for (final id in ids) {
        final user = users[id];
        if (!DevotionalReview.includeProfile(user)) continue;
        final progress = debugDevotionalReviewFetchProgress != null
            ? await debugDevotionalReviewFetchProgress!(
                userId: id,
                dates: dates,
              )
            : await _db.fetchProgressInWindow(userId: id, dates: dates);
        people.add(
          DevotionalReviewPerson(
            userId: id,
            user: user,
            summary: DevotionalReview.summaryFor(
              progress: progress,
              today: today,
            ),
          ),
        );
      }
      people.sort((a, b) {
        final left = a.user?.fullname ?? a.userId;
        final right = b.user?.fullname ?? b.userId;
        return left.toLowerCase().compareTo(right.toLowerCase());
      });
      if (!mounted) return;
      setState(() {
        _dates = dates;
        _people = people;
        _loading = false;
      });
    } catch (e, st) {
      debugPrint('Error loading devotional review: $e\n$st');
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = LoadFailure.capture(e, st);
      });
    }
  }

  Future<Map<String, User>> _resolveUsers(
    AppContext appContext,
    Iterable<String> ids,
  ) async {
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
      final fetched = await _userDb.fetchUsersByIds(missing);
      for (final user in fetched) {
        resolved[user.id] = user;
        if (appContext.userById(user.id) == null) {
          appContext.addOrUpdateUser(user);
        }
      }
    }
    return resolved;
  }

  Future<void> _openNotes(DevotionalReviewPerson person, String date) async {
    final user = person.user;
    final group = widget.group;
    if (user == null || group == null) return;
    await openDevotionalNotes(
      context: context,
      target: user,
      date: date,
      targetGroups: [group],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final appContext = Provider.of<AppContext>(context, listen: false);
    context.select((AppContext c) => c.sessionEpoch);
    final group = widget.group;
    final title = group == null ? l10n.devotionalsReviewTitle : group.name;
    final canOpenNotes = group != null &&
        _people.any(
          (person) => DevotionalAccess.canOpenNotes(
            viewer: appContext.currentUser,
            guest: appContext.isCurrentUserGuest,
            targetUserId: person.userId,
            targetGroups: [group],
          ),
        );

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: _loading
          ? LoadProgressBody(
              message: l10n.devotionalsReviewLoading,
              completedSteps: 0,
              totalSteps: 1,
            )
          : _error != null
              ? LoadProgressBody(
                  message: l10n.devotionalsReviewLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _error,
                  onRetry: _load,
                )
              : ResponsiveContent(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      if (group == null)
                        _groupList(l10n)
                      else
                        _grid(l10n, canOpenNotes),
                    ],
                  ),
                ),
    );
  }

  Widget _groupList(AppLocalizations l10n) {
    if (_groups.isEmpty) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsReviewTitle,
        body: l10n.devotionalsReviewEmpty,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.devotionalsReviewHint,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 12),
        for (final group in _groups) ...[
          InfoSectionCard(
            icon: Icons.groups_outlined,
            title: group.name,
            subtitle: l10n.devotionalsReviewOpenGroup,
            content: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => DevotionalReviewPage(group: group),
                    ),
                  );
                },
                child: Text(l10n.devotionalsReviewOpenGroup),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _grid(AppLocalizations l10n, bool canOpenNotes) {
    if (_people.isEmpty) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: widget.group?.name ?? l10n.devotionalsReviewTitle,
        body: l10n.devotionalsReviewEmpty,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          canOpenNotes
              ? l10n.devotionalsReviewNotesHint
              : l10n.devotionalsReviewHint,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 12),
        DevotionalWeekGrid(
          people: _people,
          dates: _dates,
          canOpenNotesFor: (person) {
            final group = widget.group;
            if (group == null || person.user == null) return false;
            final appContext = Provider.of<AppContext>(context, listen: false);
            return DevotionalAccess.canOpenNotes(
              viewer: appContext.currentUser,
              guest: appContext.isCurrentUserGuest,
              targetUserId: person.userId,
              targetGroups: [group],
            );
          },
          onOpenNotes: canOpenNotes ? _openNotes : null,
          onOpenProfile: (person) {
            final user = person.user;
            if (user == null) return;
            AppLinks.openPerson(context, id: user.id, extra: user);
          },
        ),
      ],
    );
  }
}
