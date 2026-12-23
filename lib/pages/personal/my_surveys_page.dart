import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../firebase/auth_manager.dart';
import '../../firebase/db_managers/survey_request_db_manager.dart';
import '../../models/survey_request.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/surveys/survey_empty_state.dart';
import '../../utility/app_links.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/survey_todo_cache.dart';

/// Surveys assigned to the signed-in person.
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
  List<_InboxRow> _rows = const [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final appContext = Provider.of<AppContext>(context, listen: false);
      final authId = AuthManager().currentAuthUIDOrNull ?? '';
      final surveys = await _db.fetchAssignedToAuth(authId);
      final userId = appContext.currentUser.id;
      final progress = await Future.wait(surveys.map((survey) {
        return _db.fetchProgress(surveyId: survey.id, userId: userId);
      }));
      if (!mounted) return;
      setState(() {
        _rows = [
          for (var i = 0; i < surveys.length; i++)
            _InboxRow(survey: surveys[i], progress: progress[i]),
        ];
        _loading = false;
      });
      SurveyTodoCache.instance.refresh(authId: authId, userId: userId);
    } catch (error, stack) {
      if (!mounted) return;
      setState(() {
        _error = LoadFailure.capture(error, stack);
        _loading = false;
      });
    }
  }

  Future<void> _open(SurveyRequest survey) async {
    await AppLinks.openPersonalSurvey(context, id: survey.id);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    context.select((AppContext c) => c.catalogsEpoch);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: RefreshIndicator(
        onRefresh: _load,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverAppBar.large(
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              leading: PermalinkAppBarLeading.homeOrNull(context),
              title: Text(l10n.surveysYourSurveys),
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
            else if (_rows.isEmpty)
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: SurveyEmptyState(
                      icon: Icons.edit_note_rounded,
                      title: l10n.surveysInboxEmptyTitle,
                      body: l10n.surveysInboxEmptyBody,
                    ),
                  ),
                ),
              )
            else
              SliverToBoxAdapter(
                child: ResponsiveContent(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: Column(
                      children: [
                        for (var i = 0; i < _rows.length; i++) ...[
                          if (i > 0) const SizedBox(height: 12),
                          _InboxCard(
                            row: _rows[i],
                            onTap: () => _open(_rows[i].survey),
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
    final submitted = row.progress?.isSubmitted == true;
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
