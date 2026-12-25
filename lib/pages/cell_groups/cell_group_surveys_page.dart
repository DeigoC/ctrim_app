import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/survey_request.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/survey_recipients.dart';
import '../../utility/survey_session_cache.dart';
import '../../utility/survey_user_lookup.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/surveys/survey_empty_state.dart';
import 'edit_cell_group_survey_page.dart';
import 'review_cell_group_survey_page.dart';
import '../../utility/load_error_guidance.dart';

@visibleForTesting
Future<List<SurveyRequest>> Function()? debugCellGroupFetchSurveys;

/// Surveys for one cell group. Leaders and area admins manage them. Other
/// Leaders see only the ones whose answers are shared.
class CellGroupSurveysPage extends StatefulWidget {
  const CellGroupSurveysPage({
    super.key,
    required this.group,
    required this.canManage,
  });

  final CellGroup group;
  final bool canManage;

  @override
  State<CellGroupSurveysPage> createState() => _CellGroupSurveysPageState();
}

class _CellGroupSurveysPageState extends State<CellGroupSurveysPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  List<SurveyRequest> _surveys = const [];
  bool _loading = true;
  Object? _error;
  int _token = 0;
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
    final authId = appContext.currentUser.authID;
    SurveySessionCache.bindViewer(
      authId: authId,
      userId: appContext.currentUser.id,
    );
    final cached = _cachedList(appContext, authId);
    if (cached == null) return;
    _surveys = cached;
    _loading = false;
  }

  List<SurveyRequest>? _cachedList(AppContext appContext, String authId) {
    final groupId = widget.group.id;
    if (appContext.currentUser.isAreaAdmin) {
      return SurveySessionCache.groupAll(authId: authId, groupId: groupId);
    }
    if (widget.canManage) {
      return SurveySessionCache.groupManaged(authId: authId, groupId: groupId);
    }
    return SurveySessionCache.groupShared(authId: authId, groupId: groupId);
  }

  void _storeList(
    AppContext appContext,
    String authId,
    List<SurveyRequest> surveys,
  ) {
    final groupId = widget.group.id;
    if (appContext.currentUser.isAreaAdmin) {
      SurveySessionCache.putGroupAll(
        authId: authId,
        groupId: groupId,
        surveys: surveys,
      );
      return;
    }
    if (widget.canManage) {
      SurveySessionCache.putGroupManaged(
        authId: authId,
        groupId: groupId,
        surveys: surveys,
      );
      return;
    }
    SurveySessionCache.putGroupShared(
      authId: authId,
      groupId: groupId,
      surveys: surveys,
    );
  }

  Future<void> _load() async {
    final token = ++_token;
    final keepContent = !_loading && _error == null;
    if (!keepContent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final surveys = await _fetch();
      if (!mounted || token != _token) return;
      final appContext = Provider.of<AppContext>(context, listen: false);
      final authId = appContext.currentUser.authID;
      SurveySessionCache.bindViewer(
        authId: authId,
        userId: appContext.currentUser.id,
      );
      _storeList(appContext, authId, surveys);
      setState(() {
        _surveys = surveys;
        _loading = false;
        _error = null;
      });
      if (widget.canManage && debugCellGroupFetchSurveys == null) {
        await _refreshDenorm(surveys, token);
      }
    } catch (error, stack) {
      if (!mounted || token != _token) return;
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

  Future<List<SurveyRequest>> _fetch() {
    if (debugCellGroupFetchSurveys != null) {
      return debugCellGroupFetchSurveys!();
    }
    final groupId = widget.group.id;
    final appContext = Provider.of<AppContext>(context, listen: false);
    if (appContext.currentUser.isAreaAdmin) {
      return _db.fetchAllForCellGroup(groupId);
    }
    if (widget.canManage) {
      final authId =
          AuthManager().currentAuthUIDOrNull ?? appContext.currentUser.authID;
      return _db.fetchManagedForCellGroup(
        cellGroupId: groupId,
        managerAuthId: authId,
      );
    }
    return _db.fetchSharedForCellGroup(groupId);
  }

  Future<void> _refreshDenorm(List<SurveyRequest> surveys, int token) async {
    final leaders = widget.group.leaderAuthIds.toList();
    final appContext = Provider.of<AppContext>(context, listen: false);
    final users = await lookupSurveyUsers(
      appContext: appContext,
      ids: surveys.expand((survey) => survey.recipientIds),
    );
    if (!mounted || token != _token) return;
    for (final survey in surveys) {
      if (!sameStringSet(survey.managerAuthIds, leaders)) {
        try {
          await _db.updateManagerAuthIds(
            surveyId: survey.id,
            leaderAuthIds: leaders,
          );
          survey.setManagerAuthIds(leaders);
        } catch (error) {
          debugPrint('Survey manager refresh failed: $error');
        }
      }
      final authIds = surveyRecipientAuthIds(
        recipientIds: survey.recipientIds.toList(),
        userById: (id) => users[id],
      );
      if (sameStringSet(survey.recipientAuthIds, authIds)) continue;
      try {
        await _db.updateRecipientAuthIds(
          surveyId: survey.id,
          recipientAuthIds: authIds,
        );
        survey.setRecipientAuthIds(authIds);
      } catch (error) {
        debugPrint('Survey recipient refresh failed: $error');
      }
      SurveySessionCache.putSurvey(survey);
    }
  }

  Future<void> _openEditor({SurveyRequest? existing}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditCellGroupSurveyPage(
          group: widget.group,
          existing: existing,
        ),
      ),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _openReview(SurveyRequest survey) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => ReviewCellGroupSurveyPage(
          group: widget.group,
          survey: survey,
          canManage: widget.canManage,
        ),
      ),
    );
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final canManage = widget.canManage;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      floatingActionButton: canManage && !_loading && _error == null
          ? FloatingActionButton.extended(
              onPressed: () => _openEditor(),
              icon: const Icon(Icons.add),
              label: Text(l10n.surveysNew),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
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
            else
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding:
                        EdgeInsets.fromLTRB(16, 16, 16, canManage ? 96 : 32),
                    child: _surveys.isEmpty
                        ? SurveyEmptyState(
                            icon: Icons.edit_note_rounded,
                            title: l10n.surveysEmptyTitle,
                            body: l10n.surveysEmptyBody,
                            action: canManage
                                ? FilledButton.tonalIcon(
                                    onPressed: () => _openEditor(),
                                    icon: const Icon(Icons.add),
                                    label: Text(l10n.surveysNew),
                                  )
                                : null,
                          )
                        : Column(
                            children: [
                              for (var i = 0; i < _surveys.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                _SurveyRow(
                                  survey: _surveys[i],
                                  onTap: () => _openReview(_surveys[i]),
                                ),
                              ],
                            ],
                          ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _SurveyRow extends StatelessWidget {
  const _SurveyRow({required this.survey, required this.onTap});

  final SurveyRequest survey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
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
