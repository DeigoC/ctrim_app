import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../firebase/db_managers/devotional_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/devotional_plan.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/load_error_guidance.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/responsive_content.dart';
import '../../widgets/role_access_gate.dart';
import 'devotional_review_page.dart';
import 'edit_devotional_plan_page.dart';

@visibleForTesting
Future<DevotionalPlan?> Function()? debugDevotionalManageFetchPlan;

@visibleForTesting
Future<DevotionalDay?> Function(String date)? debugDevotionalManageFetchDay;

@visibleForTesting
Future<void> Function()? debugDevotionalManageWriteToday;

/// Area-admin reading plan and the submitted-days review, off the journal page.
class DevotionalManagePage extends StatelessWidget {
  const DevotionalManagePage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return RoleAccessGate(
      allow: (user) => user.canManageVolunteers,
      deniedMessage: l10n.devotionalsManageDenied,
      child: const _DevotionalManageBody(),
    );
  }
}

class _DevotionalManageBody extends StatefulWidget {
  const _DevotionalManageBody();

  @override
  State<_DevotionalManageBody> createState() => _DevotionalManageBodyState();
}

class _DevotionalManageBodyState extends State<_DevotionalManageBody> {
  final DevotionalDBManager _db = DevotionalDBManager();
  final CloudFunctionManager _functions = CloudFunctionManager();

  bool _loading = true;
  bool _saving = false;
  bool _started = false;
  Object? _error;
  DevotionalPlan? _plan;
  DevotionalDay? _day;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final today = DevotionalLondonDate.todayIso();
      final plan = debugDevotionalManageFetchPlan != null
          ? await debugDevotionalManageFetchPlan!()
          : await _db.fetchPlan();
      final day = debugDevotionalManageFetchDay != null
          ? await debugDevotionalManageFetchDay!(today)
          : await _db.fetchDay(today);
      if (!mounted) return;
      setState(() {
        _plan = plan;
        _day = day;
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

  Future<void> _openPlanEditor({required bool rebase}) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => EditDevotionalPlanPage(
          rebase: rebase,
          initialBookIndex: _day?.bookIndex ?? _plan?.currentBookIndex ?? 0,
          initialChapter: _day?.chapter ?? _plan?.currentChapter ?? 1,
        ),
      ),
    );
    if (saved == true && mounted) {
      DialogManager.showSnackBar(
        context: context,
        message: AppLocalizations.of(context)!.devotionalsPlanSaved,
      );
      await _load();
    }
  }

  Future<void> _writeToday() async {
    setState(() => _saving = true);
    try {
      if (debugDevotionalManageWriteToday != null) {
        await debugDevotionalManageWriteToday!();
      } else {
        await _functions.advanceDevotionalPlanNow();
      }
      if (!mounted) return;
      await _load();
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    context.select((AppContext c) => c.sessionEpoch);

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(l10n.devotionalsManageTitle),
        backgroundColor: colorScheme.surface,
        surfaceTintColor: colorScheme.surfaceTint,
      ),
      body: _loading
          ? LoadProgressBody(
              message: l10n.devotionalsManageLoading,
              completedSteps: 0,
              totalSteps: 1,
            )
          : _error != null
              ? LoadProgressBody(
                  message: l10n.devotionalsManageLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                  error: _error,
                  onRetry: _load,
                )
              : ResponsiveContent(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    children: [
                      _planCard(l10n),
                      const SizedBox(height: 16),
                      _reviewCard(l10n),
                    ],
                  ),
                ),
    );
  }

  Widget _planCard(AppLocalizations l10n) {
    final started = _plan?.hasStart == true;
    return InfoSectionCard(
      icon: Icons.tune_rounded,
      title: l10n.devotionalsPlanTitle,
      subtitle: _day?.reference ?? '',
      content: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (!started)
            FilledButton.tonal(
              onPressed: _saving ? null : () => _openPlanEditor(rebase: false),
              child: Text(l10n.devotionalsSetPlan),
            )
          else ...[
            FilledButton.tonal(
              onPressed: _saving ? null : () => _openPlanEditor(rebase: true),
              child: Text(l10n.devotionalsRebasePlan),
            ),
            OutlinedButton(
              onPressed: _saving ? null : _writeToday,
              child: Text(l10n.devotionalsWriteToday),
            ),
          ],
        ],
      ),
    );
  }

  Widget _reviewCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.calendar_view_week_outlined,
      title: l10n.devotionalsReviewTitle,
      subtitle: l10n.devotionalsReviewSubtitle,
      content: Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const DevotionalReviewPage(),
              ),
            );
          },
          child: Text(l10n.devotionalsReviewOpen),
        ),
      ),
    );
  }
}
