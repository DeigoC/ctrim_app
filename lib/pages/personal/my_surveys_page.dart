import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/survey_request.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/landing_photo_urls.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/personal_survey_lists.dart';
import '../../utility/survey_access.dart';
import '../../utility/survey_session_cache.dart';
import '../../utility/survey_todo_cache.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/media/landing_photo_band.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/surveys/survey_empty_state.dart';
import '../cell_groups/edit_cell_group_survey_page.dart';
import '../cell_groups/select_survey_cell_group_page.dart';

@visibleForTesting
Future<List<SurveyRequest>> Function(String authId)? debugPersonalFetchAssigned;

@visibleForTesting
Future<List<SurveyRequest>> Function(String authId)? debugPersonalFetchManaged;

@visibleForTesting
Future<List<SurveyRequest>> Function()? debugPersonalFetchAll;

@visibleForTesting
Future<List<SurveyRequest>> Function()? debugPersonalFetchShared;

@visibleForTesting
Future<SurveyProgress?> Function({
  required String surveyId,
  required String userId,
})? debugPersonalFetchProgress;

/// Personal Surveys home: assigned answers, surveys this person runs, and
/// shared surveys a Leader may review.
class MySurveysPage extends StatefulWidget {
  const MySurveysPage({super.key});

  @override
  State<MySurveysPage> createState() => _MySurveysPageState();
}

class _InboxRow {
  _InboxRow({required this.survey, this.progress});

  final SurveyRequest survey;
  final SurveyProgress? progress;
}

class _MySurveysPageState extends State<MySurveysPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  List<_InboxRow> _assigned = const [];
  PersonalSurveyLists _lists = const PersonalSurveyLists(
    assigned: [],
    managed: [],
    sharedReview: [],
  );
  bool _loading = true;
  Object? _error;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _hydrateFromCache();
    _load();
  }

  void _hydrateFromCache() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final user = appContext.currentUser;
    final authId = user.authID;
    SurveySessionCache.bindViewer(authId: authId, userId: user.id);
    final assigned = SurveySessionCache.assigned(authId);
    if (assigned == null) return;
    if (!SurveySessionCache.assignedProgressReady(
      userId: user.id,
      surveys: assigned,
    )) {
      return;
    }
    final showManageLists = SurveyAccess.showsSurveyManageLists(
      actor: user,
      groups: appContext.allCellGroups,
      isGuest: appContext.isCurrentUserGuest,
      authId: authId,
    );
    List<SurveyRequest> managed = const [];
    List<SurveyRequest> shared = const [];
    if (showManageLists && user.isAreaAdmin) {
      final all = SurveySessionCache.allCellGroup(authId);
      if (all == null) return;
      managed = all;
    } else if (showManageLists) {
      final cachedManaged = SurveySessionCache.managed(authId);
      if (cachedManaged == null) return;
      managed = cachedManaged;
      if (user.isLeader) {
        final cachedShared = SurveySessionCache.shared(authId);
        if (cachedShared == null) return;
        shared = cachedShared;
      }
    }
    final lists = splitPersonalSurveyLists(
      assigned: assigned,
      managed: managed,
      shared: shared,
    );
    _lists = lists;
    _assigned = [
      for (final survey in lists.assigned)
        _InboxRow(
          survey: survey,
          progress: SurveySessionCache.progressFor(
            surveyId: survey.id,
            userId: user.id,
          ),
        ),
    ];
    _loading = false;
  }

  Future<void> _load() async {
    final keepContent = !_loading && _error == null;
    if (!keepContent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final appContext = Provider.of<AppContext>(context, listen: false);
      final user = appContext.currentUser;
      final authId = user.authID;
      SurveySessionCache.bindViewer(authId: authId, userId: user.id);
      final showManageLists = SurveyAccess.showsSurveyManageLists(
        actor: user,
        groups: appContext.allCellGroups,
        isGuest: appContext.isCurrentUserGuest,
        authId: authId,
      );
      final assignedFuture = debugPersonalFetchAssigned != null
          ? debugPersonalFetchAssigned!(authId)
          : _db.fetchAssignedToAuth(authId);
      Future<List<SurveyRequest>> managedFuture =
          Future<List<SurveyRequest>>.value(const []);
      Future<List<SurveyRequest>> sharedFuture =
          Future<List<SurveyRequest>>.value(const []);
      if (showManageLists && user.isAreaAdmin) {
        managedFuture = debugPersonalFetchAll != null
            ? debugPersonalFetchAll!()
            : _db.fetchAllCellGroupSurveys();
      } else if (showManageLists) {
        managedFuture = debugPersonalFetchManaged != null
            ? debugPersonalFetchManaged!(authId)
            : _db.fetchManagedForAuth(authId);
        if (user.isLeader) {
          sharedFuture = debugPersonalFetchShared != null
              ? debugPersonalFetchShared!()
              : _db.fetchAllShared();
        }
      }
      final assigned = await assignedFuture;
      final managed = await managedFuture;
      final shared = await sharedFuture;
      final lists = splitPersonalSurveyLists(
        assigned: assigned,
        managed: managed,
        shared: shared,
      );
      final userId = user.id;
      final progress = await Future.wait(lists.assigned.map((survey) {
        if (debugPersonalFetchProgress != null) {
          return debugPersonalFetchProgress!(
            surveyId: survey.id,
            userId: userId,
          );
        }
        return _db.fetchProgress(surveyId: survey.id, userId: userId);
      }));
      SurveySessionCache.putAssigned(authId, assigned);
      if (showManageLists && user.isAreaAdmin) {
        SurveySessionCache.putAllCellGroup(authId, managed);
      } else if (showManageLists) {
        SurveySessionCache.putManaged(authId, managed);
        if (user.isLeader) {
          SurveySessionCache.putShared(authId, shared);
        }
      }
      for (var i = 0; i < lists.assigned.length; i++) {
        SurveySessionCache.putProgress(
          surveyId: lists.assigned[i].id,
          userId: userId,
          progress: progress[i],
        );
      }
      if (!mounted) return;
      setState(() {
        _lists = lists;
        _assigned = [
          for (var i = 0; i < lists.assigned.length; i++)
            _InboxRow(survey: lists.assigned[i], progress: progress[i]),
        ];
        _loading = false;
        _error = null;
      });
      SurveyTodoCache.instance.refresh(authId: authId, userId: userId);
    } catch (error, stack) {
      if (!mounted) return;
      if (keepContent) {
        setState(() => _loading = false);
        return;
      }
      setState(() {
        _error = LoadFailure.capture(error, stack);
        _loading = false;
      });
    }
  }

  List<CellGroup> _createGroups(AppContext appContext) {
    return SurveyAccess.groupsForSurveyCreate(
      actor: appContext.currentUser,
      groups: appContext.allCellGroups,
      isGuest: appContext.isCurrentUserGuest,
      authId: appContext.currentUser.authID,
    );
  }

  Future<void> _openAssigned(SurveyRequest survey) async {
    await AppLinks.openPersonalSurvey(context, id: survey.id);
    if (mounted) _load();
  }

  Future<void> _openReview(SurveyRequest survey) async {
    await AppLinks.openPersonalSurvey(context, id: survey.id, review: true);
    if (mounted) _load();
  }

  Future<void> _create() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final groups = _createGroups(appContext);
    if (groups.isEmpty) return;
    CellGroup? group = groups.length == 1 ? groups.first : null;
    group ??= await Navigator.of(context).push<CellGroup>(
      MaterialPageRoute(
        builder: (_) => SelectSurveyCellGroupPage(groups: groups),
      ),
    );
    if (group == null || !mounted) return;
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditCellGroupSurveyPage(group: group!),
      ),
    );
    if (saved == true && mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appContext = Provider.of<AppContext>(context, listen: false);
    context.select((AppContext c) => c.catalogsEpoch);
    final canCreate = SurveyAccess.canCreateSurvey(
      actor: appContext.currentUser,
      groups: appContext.allCellGroups,
      isGuest: appContext.isCurrentUserGuest,
      authId: appContext.currentUser.authID,
    );
    final showManageLists = SurveyAccess.showsSurveyManageLists(
      actor: appContext.currentUser,
      groups: appContext.allCellGroups,
      isGuest: appContext.isCurrentUserGuest,
      authId: appContext.currentUser.authID,
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      floatingActionButton: canCreate && !_loading && _error == null
          ? FloatingActionButton.extended(
              onPressed: _create,
              icon: const Icon(Icons.add),
              label: Text(l10n.surveysNew),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar.large(
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              leading: PermalinkAppBarLeading.homeOrNull(context),
              title: Text(l10n.surveysTitle),
            ),
            if (_loading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.surveysLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.surveysLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _error,
                  onRetry: _load,
                ),
              )
            else ...[
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                    child: LandingPhotoBand.hero(
                      imageUrl: LandingPhotoUrls.surveysLanding,
                      height: LandingPhotoBand.landingHeroHeightOf(context),
                      alignment: Alignment.centerLeft,
                    ),
                  ),
                ),
              ),
              if (_lists.isEmpty)
                SliverToBoxAdapter(
                  child: ResponsiveContent(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        24,
                        16,
                        canCreate ? 96 : 32,
                      ),
                      child: SurveyEmptyState(
                        icon: Icons.edit_note_rounded,
                        title: canCreate
                            ? l10n.surveysEmptyTitle
                            : l10n.surveysInboxEmptyTitle,
                        body: canCreate
                            ? l10n.surveysPersonalEmptyManageBody
                            : l10n.surveysInboxEmptyBody,
                        action: canCreate
                            ? FilledButton.tonalIcon(
                                onPressed: _create,
                                icon: const Icon(Icons.add),
                                label: Text(l10n.surveysNew),
                              )
                            : null,
                      ),
                    ),
                  ),
                )
              else
                SliverToBoxAdapter(
                  child: ResponsiveContent(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        24,
                        16,
                        canCreate ? 96 : 32,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_assigned.isNotEmpty) ...[
                            _SectionHeading(l10n.surveysAssignedTitle),
                            const SizedBox(height: 12),
                            for (var i = 0; i < _assigned.length; i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              _InboxCard(
                                row: _assigned[i],
                                onTap: () => _openAssigned(_assigned[i].survey),
                              ),
                            ],
                          ] else if (!showManageLists) ...[
                            SurveyEmptyState(
                              icon: Icons.edit_note_rounded,
                              title: l10n.surveysInboxEmptyTitle,
                              body: l10n.surveysInboxEmptyBody,
                            ),
                          ],
                          if (_lists.managed.isNotEmpty) ...[
                            if (_assigned.isNotEmpty)
                              const SizedBox(height: 24),
                            _SectionHeading(l10n.surveysManagedTitle),
                            const SizedBox(height: 12),
                            for (var i = 0; i < _lists.managed.length; i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              _ManageCard(
                                survey: _lists.managed[i],
                                onTap: () => _openReview(_lists.managed[i]),
                              ),
                            ],
                          ],
                          if (_lists.sharedReview.isNotEmpty) ...[
                            if (_assigned.isNotEmpty ||
                                _lists.managed.isNotEmpty)
                              const SizedBox(height: 24),
                            _SectionHeading(l10n.surveysSharedReviewTitle),
                            const SizedBox(height: 12),
                            for (var i = 0;
                                i < _lists.sharedReview.length;
                                i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              _ManageCard(
                                survey: _lists.sharedReview[i],
                                onTap: () =>
                                    _openReview(_lists.sharedReview[i]),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
    );
  }
}

class _InboxCard extends StatelessWidget {
  const _InboxCard({required this.row, required this.onTap});

  final _InboxRow row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final group = appContext.cellGroupById(row.survey.cellGroupId);
    final due = row.survey.dueDate;
    final submitted = row.survey.submissionIsCurrent(row.progress?.submittedAt);
    final started = row.progress?.hasStarted == true && !submitted;
    final pastDue =
        !submitted && SurveyRequest.dueDateHasPassed(due, DateTime.now());

    return Material(
      color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.survey.title,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (group != null) ...[
                const SizedBox(height: 4),
                Text(
                  group.name,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Text(
                due == null
                    ? l10n.surveysDueNone
                    : l10n.surveysDueOn(DateFormat.yMMMMd().format(due)),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              if (submitted || started || pastDue) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (submitted)
                      ColoredChip(
                        label: l10n.surveysSubmitted,
                        dense: true,
                        color: colorScheme.primary,
                      ),
                    if (started)
                      ColoredChip(
                        label: l10n.surveysDraft,
                        dense: true,
                        color: colorScheme.tertiary,
                      ),
                    if (pastDue)
                      ColoredChip(
                        label: l10n.surveysPastDue,
                        dense: true,
                        color: colorScheme.tertiary,
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageCard extends StatelessWidget {
  const _ManageCard({required this.survey, required this.onTap});

  final SurveyRequest survey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final group = appContext.cellGroupById(survey.cellGroupId);
    final due = survey.dueDate;
    final pastDue = SurveyRequest.dueDateHasPassed(due, DateTime.now());
    final dueLabel = due == null
        ? l10n.surveysDueNone
        : l10n.surveysDueOn(DateFormat.yMMMMd().format(due));

    return Material(
      color: colorScheme.surfaceContainerLow.withValues(alpha: 0.65),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colorScheme.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      survey.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (group != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        group.name,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      dueLabel,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (survey.shareReplies || pastDue) ...[
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (survey.shareReplies)
                            ColoredChip(
                              label: l10n.surveysSharedChip,
                              dense: true,
                              color: colorScheme.primary,
                            ),
                          if (pastDue)
                            ColoredChip(
                              label: l10n.surveysPastDue,
                              dense: true,
                              color: colorScheme.tertiary,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
