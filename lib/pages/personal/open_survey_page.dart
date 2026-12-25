import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/cell_group_db_manager.dart';
import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/survey_request.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/survey_access.dart';
import '../../utility/survey_session_cache.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../cell_groups/review_cell_group_survey_page.dart';
import 'answer_survey_page.dart';

@visibleForTesting
Future<SurveyRequest?> Function(String id)? debugFetchSurveyById;

@visibleForTesting
Future<CellGroup?> Function(String id)? debugFetchCellGroup;

@visibleForTesting
Widget Function(SurveyRequest survey)? debugOpenSurveyAnswerPage;

@visibleForTesting
Widget Function({
  required CellGroup group,
  required SurveyRequest survey,
  required bool canManage,
})? debugOpenSurveyReviewPage;

/// Permalink target for one survey.
///
/// A recipient opens the answer page. A manager who is not a recipient
/// opens review. [preferReview] opens review when the viewer may manage
/// or read replies, even if they are also a recipient.
class OpenSurveyPage extends StatefulWidget {
  const OpenSurveyPage({
    super.key,
    required this.surveyId,
    this.preferReview = false,
  });

  final String surveyId;
  final bool preferReview;

  @override
  State<OpenSurveyPage> createState() => _OpenSurveyPageState();
}

class _OpenSurveyPageState extends State<OpenSurveyPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  SurveyRequest? _survey;
  CellGroup? _group;
  bool _answer = false;
  bool _review = false;
  bool _canManage = false;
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
    SurveySessionCache.bindViewer(
      authId: appContext.currentUser.authID,
      userId: appContext.currentUser.id,
    );
    final survey = SurveySessionCache.surveyById(widget.surveyId);
    if (survey == null) return;
    _applySurvey(
      appContext,
      survey,
      appContext.cellGroupById(survey.cellGroupId),
    );
  }

  void _applySurvey(
    AppContext appContext,
    SurveyRequest survey,
    CellGroup? group,
  ) {
    final authId = appContext.currentUser.authID;
    final assigned = SurveyAccess.canAnswer(
      actor: appContext.currentUser,
      isGuest: appContext.isCurrentUserGuest,
      recipientIds: survey.recipientIds.toList(),
    );
    if (assigned && !widget.preferReview) {
      _survey = survey;
      _group = group;
      _answer = true;
      _review = false;
      _loading = false;
      return;
    }
    if (group == null) {
      if (assigned) {
        _survey = survey;
        _answer = true;
        _review = false;
        _loading = false;
        return;
      }
      return;
    }
    final canManage = SurveyAccess.managesCellGroupSurvey(
      actor: appContext.currentUser,
      group: group,
      isGuest: appContext.isCurrentUserGuest,
      authId: authId,
    );
    final canRead = SurveyAccess.canReadReplies(
      actor: appContext.currentUser,
      group: group,
      shareReplies: survey.shareReplies,
      isGuest: appContext.isCurrentUserGuest,
      authId: authId,
    );
    final openReview = widget.preferReview
        ? (canManage || canRead)
        : (!assigned && (canManage || canRead));
    _survey = survey;
    _group = group;
    _answer = assigned && !openReview;
    _review = openReview;
    _canManage = canManage;
    _loading = false;
  }

  Future<void> _load() async {
    final keepContent = !_loading && _survey != null && _error == null;
    if (!keepContent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final survey = debugFetchSurveyById != null
          ? await debugFetchSurveyById!(widget.surveyId)
          : await _db.fetchById(widget.surveyId);
      if (survey == null) {
        if (!mounted) return;
        setState(() {
          _survey = null;
          _group = null;
          _answer = false;
          _review = false;
          _loading = false;
        });
        return;
      }
      if (!mounted) return;
      final appContext = Provider.of<AppContext>(context, listen: false);
      SurveySessionCache.bindViewer(
        authId: appContext.currentUser.authID,
        userId: appContext.currentUser.id,
      );
      SurveySessionCache.putSurvey(survey);
      final assigned = SurveyAccess.canAnswer(
        actor: appContext.currentUser,
        isGuest: appContext.isCurrentUserGuest,
        recipientIds: survey.recipientIds.toList(),
      );
      if (assigned && !widget.preferReview) {
        setState(() {
          _applySurvey(appContext, survey, _group);
        });
        return;
      }

      CellGroup? group = appContext.cellGroupById(survey.cellGroupId);
      group ??= debugFetchCellGroup != null
          ? await debugFetchCellGroup!(survey.cellGroupId)
          : await CellGroupDBManager().fetchGroup(survey.cellGroupId);
      if (!mounted) return;
      setState(() {
        if (group == null && !assigned) {
          _survey = null;
          _group = null;
          _answer = false;
          _review = false;
          _loading = false;
          return;
        }
        _applySurvey(appContext, survey, group);
      });
    } catch (error, stack) {
      if (!mounted) return;
      if (keepContent) return;
      setState(() {
        _error = LoadFailure.capture(error, stack);
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final survey = _survey;
    if (!_loading && _error == null && survey != null) {
      if (_answer) {
        return debugOpenSurveyAnswerPage?.call(survey) ??
            AnswerSurveyPage(surveyId: survey.id);
      }
      final group = _group;
      if (_review && group != null) {
        return debugOpenSurveyReviewPage?.call(
              group: group,
              survey: survey,
              canManage: _canManage,
            ) ??
            ReviewCellGroupSurveyPage(
              group: group,
              survey: survey,
              canManage: _canManage,
            );
      }
    }

    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
        leading: PermalinkAppBarLeading.homeOrNull(context),
        title: Text(l10n.surveysYourSurveys),
      ),
      body: _loading
          ? LoadProgressBody(
              message: l10n.surveysLoading,
              completedSteps: 0,
              totalSteps: 1,
            )
          : _error != null
              ? LoadProgressBody(
                  message: l10n.surveysLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _error,
                  onRetry: _load,
                )
              : Center(child: Text(l10n.surveysCannotOpen)),
    );
  }
}
