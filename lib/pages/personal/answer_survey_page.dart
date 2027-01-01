import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/cell_group_db_manager.dart';
import '../../firebase/db_managers/event_db_manager.dart';
import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/event/event_head.dart';
import '../../models/survey_request.dart';
import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/pdf_file_share.dart';
import '../../utility/quill_pdf_export.dart';
import '../../utility/survey_access.dart';
import '../../utility/survey_pdf_export.dart';
import '../../utility/survey_session_cache.dart';
import '../../utility/survey_user_lookup.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/posts/post_head.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/user_avatar.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/survey_todo_cache.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/surveys/survey_question_fields.dart';
import '../../firebase/auth_manager.dart';
import '../cell_groups/review_survey_person_page.dart';

@visibleForTesting
Future<SurveyRequest?> Function(String id)? debugAnswerFetchSurveyById;

@visibleForTesting
Future<SurveyResponse?> Function({
  required String surveyId,
  required String userId,
})? debugAnswerFetchResponse;

@visibleForTesting
Future<SurveyProgress?> Function({
  required String surveyId,
  required String userId,
})? debugAnswerFetchProgress;

@visibleForTesting
Future<CellGroup?> Function(String id)? debugAnswerFetchCellGroup;

@visibleForTesting
Future<void> Function({
  required String surveyId,
  required String userId,
  required String authId,
})? debugAnswerMarkSubmitted;

class AnswerSurveyPage extends StatefulWidget {
  const AnswerSurveyPage({
    super.key,
    required this.surveyId,
    this.preview = false,
  });

  final String surveyId;

  /// Read-only form for a manager. No draft, submit, progress, or response write.
  final bool preview;

  @override
  State<AnswerSurveyPage> createState() => _AnswerSurveyPageState();
}

class _PeerSubmissionRow {
  _PeerSubmissionRow({required this.userId, this.user, this.progress});

  final String userId;
  User? user;
  SurveyProgress? progress;
}

class _AnswerSurveyPageState extends State<AnswerSurveyPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  final GlobalKey _sharePdfButtonKey = GlobalKey();
  SurveyRequest? _survey;
  CellGroup? _group;
  List<EventHead> _posts = const [];
  List<_PeerSubmissionRow> _peerRows = const [];
  final Map<String, SurveyAnswer> _answers = {};
  bool _loading = true;
  Object? _error;
  bool _submitted = false;
  bool _hasSubmittedOnce = false;
  bool _needsResubmit = false;
  bool _assigned = false;
  bool _allowPop = false;
  String _initialSignature = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load({bool keepText = false}) async {
    if (!keepText) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final appContext = Provider.of<AppContext>(context, listen: false);
      SurveySessionCache.bindViewer(
        authId: appContext.currentUser.authID,
        userId: appContext.currentUser.id,
      );
      final surveyFuture = debugAnswerFetchSurveyById != null
          ? debugAnswerFetchSurveyById!(widget.surveyId)
          : _db.fetchById(widget.surveyId);
      final responseFuture = widget.preview
          ? Future<SurveyResponse?>.value(null)
          : debugAnswerFetchResponse != null
              ? debugAnswerFetchResponse!(
                  surveyId: widget.surveyId,
                  userId: appContext.currentUser.id,
                )
              : _db.fetchResponse(
                  surveyId: widget.surveyId,
                  userId: appContext.currentUser.id,
                );
      final survey =
          await surveyFuture ?? SurveySessionCache.surveyById(widget.surveyId);
      if (survey == null) {
        throw StateError('missing');
      }
      SurveySessionCache.putSurvey(survey);
      final response = await responseFuture;
      final posts = survey.postIds.isEmpty
          ? const <EventHead>[]
          : await EventHeadDBManager()
              .fetchExistingHeadsFromList(survey.postIds.toList());
      final byId = {for (final head in posts) head.id: head};
      if (!mounted) return;
      if (!widget.preview) {
        SurveySessionCache.putProgress(
          surveyId: survey.id,
          userId: appContext.currentUser.id,
          progress: response == null
              ? null
              : SurveyProgress(
                  userId: appContext.currentUser.id,
                  submittedAt: response.submittedAt,
                  updatedAt: response.updatedAt,
                ),
        );
      }
      final submitted = survey.submissionIsCurrent(response?.submittedAt);
      final hasSubmittedOnce = !widget.preview && response?.isSubmitted == true;
      final needsResubmit = !widget.preview &&
          response?.isSubmitted == true &&
          survey.allowResubmit &&
          !submitted;
      if (hasSubmittedOnce) {
        await _markSubmitted(survey, appContext);
      }
      final group = await _loadGroup(appContext, survey);
      final peerRows = await _loadPeerRows(
        appContext: appContext,
        survey: survey,
        hasSubmittedOnce: hasSubmittedOnce,
      );
      if (!keepText) {
        _answers
          ..clear()
          ..addAll({
            for (final answer in survey.answersAligned(
              response?.answers.toList() ?? const [],
            ))
              answer.questionId: answer,
          });
      } else {
        final aligned = {
          for (final answer in survey.answersAligned(
            response?.answers.toList() ?? const [],
          ))
            answer.questionId: answer,
        };
        for (final question in survey.questions) {
          _answers.putIfAbsent(
            question.id,
            () => aligned[question.id]!,
          );
        }
      }
      setState(() {
        _survey = survey;
        _group = group;
        _peerRows = peerRows;
        _posts = [
          for (final id in survey.postIds)
            if (byId[id] != null) byId[id]!,
        ];
        _submitted = submitted;
        _hasSubmittedOnce = hasSubmittedOnce;
        _needsResubmit = needsResubmit;
        _assigned = widget.preview
            ? !appContext.isCurrentUserGuest &&
                appContext.currentUser.isProfileActive
            : SurveyAccess.canAnswer(
                actor: appContext.currentUser,
                isGuest: appContext.isCurrentUserGuest,
                recipientIds: survey.recipientIds.toList(),
              );
        _loading = false;
        if (!keepText) _initialSignature = _signature();
      });
    } catch (error, stack) {
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(error, stack);
        _loading = false;
      });
    }
  }

  String _signature() {
    final survey = _survey;
    if (survey == null) return '';
    return [
      for (final answer in _currentAnswers()) answer.toJson().toString(),
    ].join('§');
  }

  bool get _canEditAnswers =>
      !widget.preview && (!_submitted || _survey?.allowResubmit == true);

  /// Current submission is in, the form is not a preview, and a resubmit
  /// unlock or half-edited form is not on screen.
  bool get _canExportSubmittedAnswers {
    if (widget.preview || !_assigned || _loading || _error != null) {
      return false;
    }
    final survey = _survey;
    if (survey == null || !_submitted || _needsResubmit) {
      return false;
    }
    if (survey.allowResubmit && _isDirty) {
      return false;
    }
    return true;
  }

  bool get _isDirty =>
      _canEditAnswers && _survey != null && _signature() != _initialSignature;

  bool get _requiredFilled {
    final survey = _survey;
    if (survey == null) return false;
    return survey.questionsMissingRequiredAnswers(_currentAnswers()).isEmpty;
  }

  List<SurveyAnswer> _currentAnswers() {
    final survey = _survey;
    if (survey == null) return const [];
    return survey.answersAligned(_answers.values.toList());
  }

  Future<void> _saveDraft() async {
    if (widget.preview) return;
    final l10n = AppLocalizations.of(context)!;
    final appContext = Provider.of<AppContext>(context, listen: false);
    final survey = _survey;
    if (survey == null) return;
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.surveysSaving,
      errorTitle: l10n.surveysAnswerFailed,
      action: () => _db.saveDraft(
        surveyId: survey.id,
        userId: appContext.currentUser.id,
        answers: _currentAnswers(),
      ),
    );
    if (!ok || !mounted) return;
    final previous = SurveySessionCache.progressFor(
      surveyId: survey.id,
      userId: appContext.currentUser.id,
    );
    SurveySessionCache.putProgress(
      surveyId: survey.id,
      userId: appContext.currentUser.id,
      progress: SurveyProgress(
        userId: appContext.currentUser.id,
        submittedAt: previous?.submittedAt,
        updatedAt: DateTime.now(),
      ),
    );
    setState(() => _initialSignature = _signature());
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.surveysDraftSaved)),
    );
  }

  Future<void> _submit() async {
    if (widget.preview) return;
    final l10n = AppLocalizations.of(context)!;
    final survey = _survey;
    final appContext = Provider.of<AppContext>(context, listen: false);
    if (survey == null) return;
    final answers = _currentAnswers();
    final requiredBlanks = survey.questionsMissingRequiredAnswers(answers);
    if (requiredBlanks.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.surveysSubmitNeedRequired)),
      );
      return;
    }
    final optionalBlanks = survey.questionsMissingOptionalAnswers(answers);
    final message = StringBuffer(
      survey.allowResubmit
          ? l10n.surveysSubmitConfirmBodyUnlocked
          : l10n.surveysSubmitConfirmBody,
    );
    if (optionalBlanks.isNotEmpty) {
      message
        ..writeln()
        ..writeln()
        ..write(l10n.surveysSubmitEmptyIntro);
      for (final question in optionalBlanks) {
        message
          ..writeln()
          ..write('• ${question.prompt}');
      }
    }
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.surveysSubmitConfirmTitle,
      content: message.toString(),
      confirmText: l10n.surveysSubmit,
    );
    if (!confirmed || !mounted) return;
    final ok = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.surveysSaving,
      errorTitle: l10n.surveysAnswerFailed,
      action: () => _db.submit(
        surveyId: survey.id,
        userId: appContext.currentUser.id,
        answers: answers,
      ),
    );
    if (!ok || !mounted) return;
    await _markSubmitted(survey, appContext);
    if (!mounted) return;
    SurveySessionCache.putProgress(
      surveyId: survey.id,
      userId: appContext.currentUser.id,
      progress: SurveyProgress(
        userId: appContext.currentUser.id,
        submittedAt: DateTime.now(),
        updatedAt: DateTime.now(),
      ),
    );
    setState(() {
      _submitted = true;
      _hasSubmittedOnce = true;
      _needsResubmit = false;
      _initialSignature = _signature();
    });
    final authId = AuthManager().currentAuthUIDOrNull ?? '';
    SurveyTodoCache.instance.refresh(
      authId: authId,
      userId: appContext.currentUser.id,
    );
    await _load(keepText: true);
  }

  Future<void> _exportSurveyPdf() async {
    final l10n = AppLocalizations.of(context)!;
    final survey = _survey;
    if (survey == null || !_canExportSubmittedAnswers) return;
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.surveysSharePdfConfirmTitle,
      content: l10n.surveysSharePdfConfirmBody,
      confirmText: l10n.surveysSharePdfConfirmAction,
      cancelText: l10n.cancel,
      icon: Icons.picture_as_pdf_outlined,
    );
    if (!confirmed || !mounted) return;

    final answers = _currentAnswers();
    Uint8List? bytes;
    final built = await DialogManager.runWithProgressDialog(
      context: context,
      title: l10n.sharePdfPreparing,
      action: () async {
        bytes = await QuillPdfExport.surveyAnswersPdf(
          title: survey.title,
          surveyId: survey.id,
          sections: SurveyPdfExport.sections(
            survey: survey,
            answers: answers,
          ),
          pictureFailedMessage: l10n.sharePdfPictureFailed,
          noAnswerMessage: l10n.surveysNoAnswer,
        );
      },
    );
    if (!built || bytes == null || !mounted) return;

    final box =
        _sharePdfButtonKey.currentContext?.findRenderObject() as RenderBox?;
    final origin = box != null && box.hasSize
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    final method = await PdfFileShare.share(
      bytes: bytes!,
      filename: SurveyPdfExport.filename(
        title: survey.title,
        surveyId: survey.id,
      ),
      sharePositionOrigin: origin,
      subject: survey.title,
    );
    if (method == null || !mounted) return;
    Provider.of<AppContext>(context, listen: false).analytics.logShare(
          contentType: 'survey_answers_pdf',
          method: method,
          itemId: survey.id,
        );
  }

  Future<void> _markSubmitted(
    SurveyRequest survey,
    AppContext appContext,
  ) async {
    final authId = appContext.currentUser.authID.trim().isNotEmpty
        ? appContext.currentUser.authID.trim()
        : (AuthManager().currentAuthUIDOrNull ?? '');
    if (debugAnswerMarkSubmitted != null) {
      await debugAnswerMarkSubmitted!(
        surveyId: survey.id,
        userId: appContext.currentUser.id,
        authId: authId,
      );
      return;
    }
    if (debugAnswerFetchSurveyById != null) return;
    try {
      await _db.markSubmittedAuth(
        surveyId: survey.id,
        userId: appContext.currentUser.id,
        authId: authId,
      );
    } catch (error, stack) {
      debugPrint('Survey submitted mark failed: $error\n$stack');
    }
  }

  Future<CellGroup?> _loadGroup(
    AppContext appContext,
    SurveyRequest survey,
  ) async {
    final local = appContext.cellGroupById(survey.cellGroupId);
    if (local != null) return local;
    if (debugAnswerFetchCellGroup != null) {
      return debugAnswerFetchCellGroup!(survey.cellGroupId);
    }
    if (debugAnswerFetchSurveyById != null) return null;
    return CellGroupDBManager().fetchGroup(survey.cellGroupId);
  }

  Future<List<_PeerSubmissionRow>> _loadPeerRows({
    required AppContext appContext,
    required SurveyRequest survey,
    required bool hasSubmittedOnce,
  }) async {
    final canReadPeers = SurveyAccess.canReadPeerSubmissions(
      actor: appContext.currentUser,
      shareWithMembers: survey.shareWithMembers,
      isGuest: appContext.isCurrentUserGuest,
      recipientIds: survey.recipientIds.toList(),
      viewerSubmittedAt: hasSubmittedOnce ? DateTime.now() : null,
    );
    if (widget.preview || !canReadPeers) return const [];
    final users = await lookupSurveyUsers(
      appContext: appContext,
      ids: survey.recipientIds,
    );
    final otherIds = [
      for (final userId in survey.recipientIds)
        if (userId != appContext.currentUser.id) userId,
    ];
    final progress = await Future.wait(otherIds.map((userId) async {
      try {
        final row = debugAnswerFetchProgress != null
            ? await debugAnswerFetchProgress!(
                surveyId: survey.id,
                userId: userId,
              )
            : await _db.fetchProgress(
                surveyId: survey.id,
                userId: userId,
              );
        return (progress: row, failed: false);
      } catch (_) {
        return (progress: null, failed: true);
      }
    }));
    final rows = <_PeerSubmissionRow>[];
    for (var i = 0; i < otherIds.length; i++) {
      final userId = otherIds[i];
      if (!progress[i].failed) {
        SurveySessionCache.putProgress(
          surveyId: survey.id,
          userId: userId,
          progress: progress[i].progress,
        );
      }
      if (!SurveyAccess.canOpenPeerPersonAnswers(
        canReadPeerSubmissions: true,
        person: users[userId],
        survey: survey,
        progress: progress[i].progress,
      )) {
        continue;
      }
      rows.add(
        _PeerSubmissionRow(
          userId: userId,
          user: users[userId],
          progress: progress[i].progress,
        ),
      );
    }
    return rows;
  }

  Future<void> _openPeer(_PeerSubmissionRow row) async {
    final survey = _survey;
    final group = _group;
    if (survey == null || group == null) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ReviewSurveyPersonPage(
          group: group,
          survey: survey,
          userId: row.userId,
          user: row.user,
          peerView: true,
        ),
      ),
    );
  }

  void _leave() {
    if (_allowPop) return;
    setState(() => _allowPop = true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop();
    });
  }

  Future<void> _maybePop() async {
    if (_allowPop) return;
    if (!_isDirty) {
      _leave();
      return;
    }
    final discard = await DialogManager.discardChanges(context: context);
    if (!discard || !mounted) return;
    _leave();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final survey = _survey;

    return PopScope(
      canPop: widget.preview || _allowPop,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _maybePop();
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: RefreshIndicator(
          onRefresh: () => _load(keepText: true),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: colorScheme.surface,
                surfaceTintColor: colorScheme.surfaceTint,
                title: Text(
                  widget.preview
                      ? l10n.surveysPreview
                      : (survey?.title ?? l10n.surveysYourSurveys),
                ),
                leading: PermalinkAppBarLeading.homeOrNull(
                      context,
                      onLeave: () async {
                        if (!_isDirty) return true;
                        return DialogManager.discardChanges(context: context);
                      },
                    ) ??
                    (widget.preview
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.arrow_back),
                            onPressed: _maybePop,
                          )),
                actions: [
                  if (_canExportSubmittedAnswers)
                    IconButton(
                      key: _sharePdfButtonKey,
                      tooltip: l10n.surveysSharePdfTooltip,
                      onPressed: _exportSurveyPdf,
                      icon: const Icon(Icons.picture_as_pdf_outlined),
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
              else if (_error != null || survey == null)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: LoadProgressBody(
                    message: l10n.surveysLoading,
                    completedSteps: 0,
                    totalSteps: 1,
                    error: _error ?? 'missing',
                    onRetry: () => _load(),
                  ),
                )
              else if (!_assigned)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text(l10n.surveysNotAssigned)),
                )
              else
                SliverToBoxAdapter(
                  child: ResponsiveContent(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (widget.preview) ...[
                            InfoSectionCard(
                              icon: Icons.preview_outlined,
                              title: l10n.surveysPreview,
                              subtitle: survey.title,
                              content: Text(l10n.surveysPreviewBanner),
                            ),
                            const SizedBox(height: 12),
                          ],
                          InfoSectionCard(
                            icon: survey.shareReplies
                                ? Icons.groups_outlined
                                : Icons.lock_outline,
                            title: l10n.surveysShareTitle,
                            content: Text(
                              survey.shareReplies
                                  ? l10n.surveysShareRespondentOn
                                  : l10n.surveysShareRespondentOff,
                            ),
                          ),
                          const SizedBox(height: 12),
                          InfoSectionCard(
                            icon: survey.shareWithMembers
                                ? Icons.groups_outlined
                                : Icons.lock_outline,
                            title: l10n.surveysShareWithMembersTitle,
                            content: Text(
                              survey.shareWithMembers
                                  ? l10n.surveysShareWithMembersRespondentOn
                                  : l10n.surveysShareWithMembersRespondentOff,
                            ),
                          ),
                          if (!widget.preview &&
                              survey.shareWithMembers &&
                              !_hasSubmittedOnce) ...[
                            const SizedBox(height: 12),
                            Text(
                              l10n.surveysPeerSubmissionsNeedSubmit,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (!widget.preview &&
                              survey.shareWithMembers &&
                              _hasSubmittedOnce) ...[
                            const SizedBox(height: 12),
                            InfoSectionCard(
                              icon: Icons.forum_outlined,
                              title: l10n.surveysPeerSubmissionsTitle,
                              content: _peerRows.isEmpty
                                  ? Text(
                                      l10n.surveysPeerSubmissionsEmpty,
                                      style:
                                          theme.textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    )
                                  : Column(
                                      children: [
                                        for (var i = 0;
                                            i < _peerRows.length;
                                            i++) ...[
                                          if (i > 0) const Divider(height: 20),
                                          _PeerSubmissionTile(
                                            row: _peerRows[i],
                                            onOpen: _group == null
                                                ? null
                                                : () => _openPeer(_peerRows[i]),
                                          ),
                                        ],
                                      ],
                                    ),
                            ),
                          ],
                          if (survey.description.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Text(
                              survey.description,
                              style: theme.textTheme.bodyLarge,
                            ),
                          ],
                          if (survey.dueDate != null) ...[
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  l10n.surveysDueOn(
                                    DateFormat.yMMMMd().format(survey.dueDate!),
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                if (SurveyRequest.dueDateHasPassed(
                                  survey.dueDate,
                                  DateTime.now(),
                                ))
                                  ColoredChip(
                                    label: l10n.surveysPastDue,
                                    dense: true,
                                    color: colorScheme.tertiary,
                                  ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              l10n.surveysDueLate,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                          if (_posts.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            for (final head in _posts) ...[
                              PostHead(
                                thisHead: head,
                                updatePost: () {
                                  if (mounted) setState(() {});
                                },
                              ),
                              const SizedBox(height: 12),
                            ],
                          ],
                          if (_needsResubmit) ...[
                            const SizedBox(height: 4),
                            Text(
                              l10n.surveysResubmitBanner,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ] else if (_submitted) ...[
                            const SizedBox(height: 4),
                            Text(
                              survey.allowResubmit
                                  ? l10n.surveysSubmittedCanEdit
                                  : l10n.surveysSubmittedLocked,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                          ],
                          for (final question in survey.questions) ...[
                            Text(
                              question.prompt,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (!question.required) ...[
                              const SizedBox(height: 4),
                              Text(
                                l10n.surveysQuestionOptional,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            if (!widget.preview && !_canEditAnswers)
                              SurveyAnswerView(
                                question: question,
                                answer: _answers[question.id],
                              )
                            else
                              SurveyQuestionForm(
                                key: ValueKey(
                                  '${question.id}-${question.type}',
                                ),
                                question: question,
                                answer: _answers[question.id] ??
                                    SurveyRequest.adaptAnswer(
                                      question: question,
                                    ),
                                readOnly: widget.preview,
                                onChanged: widget.preview
                                    ? null
                                    : (next) => setState(
                                          () => _answers[question.id] = next,
                                        ),
                              ),
                            const SizedBox(height: 16),
                          ],
                          if (_canEditAnswers) ...[
                            FilledButton(
                              onPressed: _requiredFilled ? _submit : null,
                              child: Text(l10n.surveysSubmit),
                            ),
                            if (!_requiredFilled) ...[
                              const SizedBox(height: 8),
                              Text(
                                l10n.surveysSubmitNeedRequired,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                            const SizedBox(height: 8),
                            FilledButton.tonal(
                              onPressed: _saveDraft,
                              child: Text(l10n.surveysSaveDraft),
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
      ),
    );
  }
}

class _PeerSubmissionTile extends StatelessWidget {
  const _PeerSubmissionTile({
    required this.row,
    required this.onOpen,
  });

  final _PeerSubmissionRow row;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final user = row.user;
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
            label: l10n.surveysSubmitted,
            dense: true,
            color: colorScheme.primary,
          ),
          if (onOpen != null) ...[
            const SizedBox(width: 4),
            Icon(Icons.chevron_right, color: colorScheme.onSurfaceVariant),
          ],
        ],
      ),
    );
    if (onOpen == null) return body;
    return Tooltip(
      message: l10n.surveysViewAnswers,
      child: InkWell(
        onTap: onOpen,
        borderRadius: BorderRadius.circular(12),
        child: body,
      ),
    );
  }
}
