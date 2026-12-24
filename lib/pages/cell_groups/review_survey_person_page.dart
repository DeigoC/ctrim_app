import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../models/cell_group.dart';
import '../../models/survey_request.dart';
import '../../models/user.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/survey_access.dart';
import '../../utility/survey_user_lookup.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/user_avatar.dart';

@visibleForTesting
Future<SurveyRequest?> Function(String id)? debugPersonAnswersFetchSurveyById;

@visibleForTesting
Future<SurveyProgress?> Function({
  required String surveyId,
  required String userId,
})? debugPersonAnswersFetchProgress;

@visibleForTesting
Future<SurveyResponse?> Function({
  required String surveyId,
  required String userId,
})? debugPersonAnswersFetchResponse;

/// One recipient's written answers. Opened from review after they have started.
class ReviewSurveyPersonPage extends StatefulWidget {
  const ReviewSurveyPersonPage({
    super.key,
    required this.group,
    required this.survey,
    required this.userId,
    this.user,
    this.peerView = false,
  });

  final CellGroup group;
  final SurveyRequest survey;
  final String userId;
  final User? user;

  /// Opened from the answer page after this viewer has submitted.
  final bool peerView;

  @override
  State<ReviewSurveyPersonPage> createState() => _ReviewSurveyPersonPageState();
}

class _ReviewSurveyPersonPageState extends State<ReviewSurveyPersonPage> {
  final SurveyRequestDBManager _db = SurveyRequestDBManager();
  late SurveyRequest _survey;
  User? _user;
  SurveyProgress? _progress;
  SurveyResponse? _response;
  bool _loading = true;
  Object? _error;
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _survey = widget.survey;
    _user = widget.user;
    _load();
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

  Future<bool> _canReadPeers(AppContext appContext) async {
    if (!widget.peerView) return false;
    SurveyProgress? own;
    SurveyResponse? ownResponse;
    try {
      own = debugPersonAnswersFetchProgress != null
          ? await debugPersonAnswersFetchProgress!(
              surveyId: _survey.id,
              userId: appContext.currentUser.id,
            )
          : await _db.fetchProgress(
              surveyId: _survey.id,
              userId: appContext.currentUser.id,
            );
    } catch (_) {
      own = null;
    }
    try {
      ownResponse = debugPersonAnswersFetchResponse != null
          ? await debugPersonAnswersFetchResponse!(
              surveyId: _survey.id,
              userId: appContext.currentUser.id,
            )
          : await _db.fetchResponse(
              surveyId: _survey.id,
              userId: appContext.currentUser.id,
            );
    } catch (_) {
      ownResponse = null;
    }
    return SurveyAccess.canReadPeerSubmissions(
      actor: appContext.currentUser,
      shareWithMembers: _survey.shareWithMembers,
      isGuest: appContext.isCurrentUserGuest,
      recipientIds: _survey.recipientIds.toList(),
      viewerSubmittedAt: own?.submittedAt ?? ownResponse?.submittedAt,
    );
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final fresh = debugPersonAnswersFetchSurveyById != null
          ? await debugPersonAnswersFetchSurveyById!(_survey.id)
          : await _db.fetchById(_survey.id);
      if (fresh != null) _survey = fresh;
      if (!mounted) return;
      final appContext = Provider.of<AppContext>(context, listen: false);
      final canRead = _canRead(appContext);
      final canReadPeers = await _canReadPeers(appContext);
      if (_user == null || _user!.id != widget.userId) {
        final users = await lookupSurveyUsers(
          appContext: appContext,
          ids: [widget.userId],
        );
        _user = users[widget.userId];
      }
      SurveyProgress? progress;
      try {
        progress = debugPersonAnswersFetchProgress != null
            ? await debugPersonAnswersFetchProgress!(
                surveyId: _survey.id,
                userId: widget.userId,
              )
            : await _db.fetchProgress(
                surveyId: _survey.id,
                userId: widget.userId,
              );
      } catch (_) {
        progress = null;
      }
      final allowed = widget.peerView
          ? SurveyAccess.canOpenPeerPersonAnswers(
              canReadPeerSubmissions: canReadPeers,
              person: _user,
              survey: _survey,
              progress: progress,
            )
          : SurveyAccess.canOpenPersonAnswers(
              canReadReplies: canRead,
              person: _user,
              progress: progress,
            );
      SurveyResponse? response;
      if (allowed) {
        response = debugPersonAnswersFetchResponse != null
            ? await debugPersonAnswersFetchResponse!(
                surveyId: _survey.id,
                userId: widget.userId,
              )
            : await _db.fetchResponse(
                surveyId: _survey.id,
                userId: widget.userId,
              );
      }
      if (!mounted) return;
      setState(() {
        _progress = progress;
        _response = response;
        _allowed = allowed;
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final title = _user?.fullname ?? l10n.surveysUnknownPerson;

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
              title: Text(title),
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
            else if (!_allowed)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      _progress?.hasStarted == true
                          ? l10n.surveysAnswersUnavailable
                          : l10n.surveysNotStartedNoAnswers,
                      textAlign: TextAlign.center,
                    ),
                  ),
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
                          icon: Icons.person_outline,
                          title: title,
                          subtitle: _survey.title,
                          content: Row(
                            children: [
                              if (_user != null)
                                MyUserAvatar(_user!, radius: 18)
                              else
                                const CircleAvatar(
                                  child: Icon(Icons.person),
                                ),
                              const SizedBox(width: 12),
                              ColoredChip(
                                label: _statusLabel(l10n),
                                dense: true,
                                color: _statusColor(colorScheme),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        for (final question in _survey.questions) ...[
                          Text(
                            question.prompt,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _answerText(l10n, question.id),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: _isBlank(question.id)
                                  ? colorScheme.onSurfaceVariant
                                  : colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 16),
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

  bool _isBlank(String questionId) {
    final text = _response?.textFor(questionId).trim() ?? '';
    return text.isEmpty;
  }

  String _answerText(AppLocalizations l10n, String questionId) {
    if (_isBlank(questionId)) return l10n.surveysNoAnswer;
    return _response!.textFor(questionId);
  }

  bool get _submittedNow =>
      _survey.submissionIsCurrent(_progress?.submittedAt) ||
      _survey.submissionIsCurrent(_response?.submittedAt);

  String _statusLabel(AppLocalizations l10n) {
    if (_submittedNow) {
      return l10n.surveysSubmitted;
    }
    return l10n.surveysStarted;
  }

  Color _statusColor(ColorScheme colorScheme) {
    if (_submittedNow) {
      return colorScheme.primary;
    }
    return colorScheme.tertiary;
  }
}
