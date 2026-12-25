import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/cell_group.dart';
import '../../models/survey_request.dart';
import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/survey_access.dart';
import '../../utility/survey_recipients.dart';
import '../../utility/survey_session_cache.dart';
import '../../utility/survey_user_lookup.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/user_avatar.dart';
import '../personal/answer_survey_page.dart';
import 'edit_cell_group_survey_page.dart';
import 'review_survey_person_page.dart';
import '../../utility/load_error_guidance.dart';

@visibleForTesting
Future<SurveyRequest?> Function(String id)? debugReviewFetchSurveyById;

@visibleForTesting
Future<SurveyProgress?> Function({
  required String surveyId,
  required String userId,
})? debugReviewFetchProgress;

class ReviewCellGroupSurveyPage extends StatefulWidget {
  const ReviewCellGroupSurveyPage({
    super.key,
    required this.group,
    required this.survey,
    required this.canManage,
  });

  final CellGroup group;
  final SurveyRequest survey;
  final bool canManage;

  @override
  State<ReviewCellGroupSurveyPage> createState() =>
      _ReviewCellGroupSurveyPageState();
}

class _ReviewRow {
  _ReviewRow({required this.userId});

  final String userId;
  User? user;
  SurveyProgress? progress;
}

class _ReviewCellGroupSurveyPageState extends State<ReviewCellGroupSurveyPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  late SurveyRequest _survey;
  List<_ReviewRow> _rows = const [];
  bool _loading = true;
  Object? _error;
  bool _sharing = false;
  bool _sharingMembers = false;
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _survey = widget.survey;
  }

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
    SurveySessionCache.bindViewer(
      authId: appContext.currentUser.authID,
      userId: appContext.currentUser.id,
    );
    final cached = SurveySessionCache.surveyById(_survey.id) ?? _survey;
    if (!SurveySessionCache.recipientsProgressReady(survey: cached)) return;
    _survey = cached;
    _rows = [
      for (final userId in cached.recipientIds)
        _ReviewRow(userId: userId)
          ..user = appContext.userById(userId)
          ..progress = SurveySessionCache.progressFor(
            surveyId: cached.id,
            userId: userId,
          ),
    ];
    _loading = false;
  }

  bool _canRead(AppContext appContext) {
    return SurveyAccess.canReadReplies(
      actor: appContext.currentUser,
      group: widget.group,
      shareReplies: _survey.shareReplies,
      isGuest: appContext.isCurrentUserGuest,
      authId: appContext.currentUser.authID,
    );
  }

  bool _canPreview(AppContext appContext) {
    return SurveyAccess.canPreviewAnswerForm(
      actor: appContext.currentUser,
      group: widget.group,
      shareReplies: _survey.shareReplies,
      isGuest: appContext.isCurrentUserGuest,
      authId: appContext.currentUser.authID,
    );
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
      final fresh = debugReviewFetchSurveyById != null
          ? await debugReviewFetchSurveyById!(_survey.id)
          : await _db.fetchById(_survey.id);
      if (fresh != null) _survey = fresh;
      if (!mounted) return;
      final appContext = Provider.of<AppContext>(context, listen: false);
      SurveySessionCache.bindViewer(
        authId: appContext.currentUser.authID,
        userId: appContext.currentUser.id,
      );
      SurveySessionCache.putSurvey(_survey);
      final users = await lookupSurveyUsers(
        appContext: appContext,
        ids: _survey.recipientIds,
      );
      final recipientIds = _survey.recipientIds.toList();
      final progress = await Future.wait(recipientIds.map((userId) {
        if (debugReviewFetchProgress != null) {
          return debugReviewFetchProgress!(
            surveyId: _survey.id,
            userId: userId,
          );
        }
        return _db.fetchProgress(
          surveyId: _survey.id,
          userId: userId,
        );
      }));
      final rows = <_ReviewRow>[];
      for (var i = 0; i < recipientIds.length; i++) {
        final userId = recipientIds[i];
        rows.add(
          _ReviewRow(userId: userId)
            ..user = users[userId]
            ..progress = progress[i],
        );
        SurveySessionCache.putProgress(
          surveyId: _survey.id,
          userId: userId,
          progress: progress[i],
        );
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
        _error = null;
      });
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

  Future<void> _edit() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditCellGroupSurveyPage(
          group: widget.group,
          existing: _survey,
        ),
      ),
    );
    if (saved == true && mounted) _load();
  }

  Future<void> _preview() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AnswerSurveyPage(
          surveyId: _survey.id,
          preview: true,
        ),
      ),
    );
  }

  Future<void> _openPerson(_ReviewRow row) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReviewSurveyPersonPage(
          group: widget.group,
          survey: _survey,
          userId: row.userId,
          user: row.user,
        ),
      ),
    );
    if (mounted) _load();
  }

  Future<void> _setShare(bool value) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _sharing = true);
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.surveysSaving,
      errorTitle: l10n.surveysSaveFailed,
      action: () => _db.setShareReplies(
        surveyId: _survey.id,
        shareReplies: value,
        leaderAuthIds: widget.group.leaderAuthIds.toList(),
      ),
    );
    if (!mounted) return;
    setState(() => _sharing = false);
    if (ok) {
      _survey.setShareReplies(value);
      SurveySessionCache.putSurvey(_survey);
      _load();
    }
  }

  Future<void> _setShareWithMembers(bool value) async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _sharingMembers = true);
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.surveysSaving,
      errorTitle: l10n.surveysSaveFailed,
      action: () => _db.setShareWithMembers(
        surveyId: _survey.id,
        shareWithMembers: value,
        leaderAuthIds: widget.group.leaderAuthIds.toList(),
      ),
    );
    if (!mounted) return;
    setState(() => _sharingMembers = false);
    if (ok) {
      _survey.setShareWithMembers(value);
      SurveySessionCache.putSurvey(_survey);
      _load();
    }
  }

  Future<void> _remind() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.surveysRemindConfirmTitle,
      content: l10n.surveysRemindConfirmBody,
      confirmText: l10n.surveysRemind,
    );
    if (!confirmed || !mounted) return;
    Map<String, dynamic>? result;
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.surveysRemindSending,
      errorTitle: l10n.surveysRemindFailed,
      action: () async {
        result = await CloudFunctionManager().remindSurveyUnsubmitted(
          surveyId: _survey.id,
        );
      },
    );
    if (!ok || !mounted) return;
    final reached = _asInt(result?['reached']);
    final unreachable = _asInt(result?['unreachable']);
    final message = reached == 0 && unreachable == 0
        ? l10n.surveysRemindNone
        : l10n.surveysRemindResult(reached, unreachable);
    await DialogManager.showAlertDialog(
      context: context,
      title: l10n.surveysRemind,
      content: message,
    );
  }

  int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final canRead = _canRead(appContext);
    final canPreview = _canPreview(appContext);
    final tally = tallySurveySubmissions(
      recipientIds: _survey.recipientIds.toList(),
      isPlaceholder: (id) =>
          _rows
              .where((row) => row.userId == id)
              .firstOrNull
              ?.user
              ?.isPlaceholder ==
          true,
      isSubmitted: (id) => _survey.submissionIsCurrent(
        _rows
            .where((row) => row.userId == id)
            .firstOrNull
            ?.progress
            ?.submittedAt,
      ),
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar(
              pinned: true,
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              leading: PermalinkAppBarLeading.homeOrNull(context),
              title: Text(_survey.title),
              actions: [
                if (widget.canManage)
                  IconButton(
                    tooltip: l10n.surveysEdit,
                    onPressed: _edit,
                    icon: const Icon(Icons.edit_outlined),
                  ),
              ],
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
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        InfoSectionCard(
                          icon: Icons.visibility_outlined,
                          title: l10n.surveysShareTitle,
                          subtitle: _survey.shareReplies
                              ? l10n.surveysShareOnDetail
                              : l10n.surveysShareOffDetail,
                          content: widget.canManage
                              ? Switch(
                                  value: _survey.shareReplies,
                                  onChanged: _sharing ? null : _setShare,
                                )
                              : Text(
                                  _survey.shareReplies
                                      ? l10n.surveysSharedChip
                                      : l10n.surveysPrivateToLeaders,
                                  style: theme.textTheme.bodyMedium,
                                ),
                        ),
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.groups_outlined,
                          title: l10n.surveysShareWithMembersTitle,
                          subtitle: _survey.shareWithMembers
                              ? l10n.surveysShareWithMembersOnDetail
                              : l10n.surveysShareWithMembersOffDetail,
                          content: widget.canManage
                              ? Switch(
                                  value: _survey.shareWithMembers,
                                  onChanged: _sharingMembers
                                      ? null
                                      : _setShareWithMembers,
                                )
                              : Text(
                                  _survey.shareWithMembers
                                      ? l10n.surveysShareWithMembersOnDetail
                                      : l10n.surveysShareWithMembersOffDetail,
                                  style: theme.textTheme.bodyMedium,
                                ),
                        ),
                        if (!canRead) ...[
                          const SizedBox(height: 12),
                          Text(
                            l10n.surveysPrivateToLeaders,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (canPreview) ...[
                          const SizedBox(height: 12),
                          FilledButton.tonalIcon(
                            onPressed: _preview,
                            icon: const Icon(Icons.preview_outlined),
                            label: Text(l10n.surveysPreview),
                          ),
                        ],
                        if (widget.canManage) ...[
                          const SizedBox(height: 12),
                          FilledButton.tonalIcon(
                            onPressed: _remind,
                            icon: const Icon(Icons.notifications_outlined),
                            label: Text(l10n.surveysRemind),
                          ),
                        ],
                        const SizedBox(height: 12),
                        InfoSectionCard(
                          icon: Icons.fact_check_outlined,
                          title: l10n.surveysReviewTitle,
                          subtitle: l10n.surveysSubmittedCount(
                            tally.submitted,
                            tally.answerable,
                          ),
                          content: Column(
                            children: [
                              if (_survey.description.isNotEmpty) ...[
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Text(_survey.description),
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (_survey.dueDate != null)
                                Align(
                                  alignment: Alignment.centerLeft,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      l10n.surveysDueOn(
                                        DateFormat.yMMMMd()
                                            .format(_survey.dueDate!),
                                      ),
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ),
                              for (var i = 0; i < _rows.length; i++) ...[
                                if (i > 0) const Divider(height: 20),
                                _PersonStatusRow(
                                  survey: _survey,
                                  row: _rows[i],
                                  canOpen: SurveyAccess.canOpenPersonAnswers(
                                    canReadReplies: canRead,
                                    person: _rows[i].user,
                                    progress: _rows[i].progress,
                                  ),
                                  onOpen: () => _openPerson(_rows[i]),
                                ),
                              ],
                            ],
                          ),
                        ),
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

class _PersonStatusRow extends StatelessWidget {
  const _PersonStatusRow({
    required this.survey,
    required this.row,
    required this.canOpen,
    required this.onOpen,
  });

  final SurveyRequest survey;
  final _ReviewRow row;
  final bool canOpen;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = row.user;
    final status = _status(l10n, colorScheme);

    final body = Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          if (user != null)
            MyUserAvatar(user, radius: 18)
          else
            const CircleAvatar(child: Icon(Icons.person)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              user?.fullname ?? l10n.surveysUnknownPerson,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          ColoredChip(
            label: status.label,
            dense: true,
            color: status.color,
          ),
          if (canOpen) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
          ],
        ],
      ),
    );

    if (!canOpen) return body;
    return Tooltip(
      message: l10n.surveysViewAnswers,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: body,
      ),
    );
  }

  _StatusChip _status(AppLocalizations l10n, ColorScheme colorScheme) {
    if (row.user?.isPlaceholder == true) {
      return _StatusChip(l10n.surveysWaitingForAccount, colorScheme.tertiary);
    }
    if (survey.submissionIsCurrent(row.progress?.submittedAt)) {
      return _StatusChip(l10n.surveysSubmitted, colorScheme.primary);
    }
    if (row.progress?.hasStarted == true) {
      return _StatusChip(l10n.surveysStarted, colorScheme.tertiary);
    }
    return _StatusChip(l10n.surveysNotStarted, colorScheme.onSurfaceVariant);
  }
}

class _StatusChip {
  const _StatusChip(this.label, this.color);
  final String label;
  final Color color;
}
