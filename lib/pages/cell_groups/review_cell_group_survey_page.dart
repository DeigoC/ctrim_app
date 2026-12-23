import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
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
import '../../utility/survey_user_lookup.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/user_avatar.dart';
import 'edit_cell_group_survey_page.dart';
import '../../utility/load_error_guidance.dart';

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
  SurveyResponse? response;
}

class _ReviewCellGroupSurveyPageState extends State<ReviewCellGroupSurveyPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  late SurveyRequest _survey;
  List<_ReviewRow> _rows = const [];
  bool _loading = true;
  Object? _error;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _survey = widget.survey;
    _load();
  }

  bool _canRead(AppContext appContext) {
    return SurveyAccess.canReadReplies(
      actor: appContext.currentUser,
      group: widget.group,
      shareReplies: _survey.shareReplies,
      isGuest: appContext.isCurrentUserGuest,
      authId: AuthManager().currentAuthUIDOrNull ?? '',
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fresh = await _db.fetchById(_survey.id);
      if (fresh != null) _survey = fresh;
      final appContext = Provider.of<AppContext>(context, listen: false);
      final canRead = _canRead(appContext);
      final users = await lookupSurveyUsers(
        appContext: appContext,
        ids: _survey.recipientIds,
      );
      final rows = <_ReviewRow>[];
      for (final userId in _survey.recipientIds) {
        final row = _ReviewRow(userId: userId)..user = users[userId];
        row.progress = await _db.fetchProgress(
          surveyId: _survey.id,
          userId: userId,
        );
        if (canRead && row.user?.isPlaceholder != true) {
          row.response = await _db.fetchResponse(
            surveyId: _survey.id,
            userId: userId,
          );
        }
        rows.add(row);
      }
      if (!mounted) return;
      setState(() {
        _rows = rows;
        _loading = false;
      });
    } catch (error, stack) {
      if (!mounted) return;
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
    if (ok) _load();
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
    final tally = tallySurveySubmissions(
      recipientIds: _survey.recipientIds.toList(),
      isPlaceholder: (id) =>
          _rows
              .where((row) => row.userId == id)
              .firstOrNull
              ?.user
              ?.isPlaceholder ==
          true,
      isSubmitted: (id) =>
          _rows
              .where((row) => row.userId == id)
              .firstOrNull
              ?.progress
              ?.isSubmitted ==
          true,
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
                        if (!canRead) ...[
                          const SizedBox(height: 12),
                          Text(
                            l10n.surveysPrivateToLeaders,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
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
                                if (i > 0) const SizedBox(height: 12),
                                _PersonAnswers(
                                  row: _rows[i],
                                  questions: _survey.questions,
                                  canRead: canRead,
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

class _PersonAnswers extends StatelessWidget {
  const _PersonAnswers({
    required this.row,
    required this.questions,
    required this.canRead,
  });

  final _ReviewRow row;
  final List<SurveyQuestion> questions;
  final bool canRead;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = row.user;
    final status = _status(l10n, colorScheme);
    final showAnswers = canRead &&
        user?.isPlaceholder != true &&
        (row.progress?.hasStarted == true || row.response != null);

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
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
            ],
          ),
          if (showAnswers) ...[
            const SizedBox(height: 12),
            for (final question in questions) ...[
              Text(
                question.prompt,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _answerText(l10n, question.id),
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: _isBlank(question.id)
                      ? colorScheme.onSurfaceVariant
                      : colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }

  bool _isBlank(String questionId) {
    final text = row.response?.textFor(questionId).trim() ?? '';
    return text.isEmpty;
  }

  String _answerText(AppLocalizations l10n, String questionId) {
    if (_isBlank(questionId)) return l10n.surveysNoAnswer;
    return row.response!.textFor(questionId);
  }

  _StatusChip _status(AppLocalizations l10n, ColorScheme colorScheme) {
    if (row.user?.isPlaceholder == true) {
      return _StatusChip(l10n.surveysWaitingForAccount, colorScheme.tertiary);
    }
    if (row.progress?.isSubmitted == true ||
        row.response?.isSubmitted == true) {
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
