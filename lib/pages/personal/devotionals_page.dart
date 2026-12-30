import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../../firebase/db_managers/devotional_db_manager.dart';
import '../../firebase/functions_manager.dart';
import '../../models/devotional_journal.dart';
import '../../models/devotional_plan.dart';
import '../../src/localization/app_localizations.dart';
import '../../utility/app_context.dart';
import '../../utility/app_links.dart';
import '../../utility/cell_group_roster_cache.dart';
import '../../utility/devotional_access.dart';
import '../../utility/devotional_journal_template.dart';
import '../../utility/devotional_london_date.dart';
import '../../utility/devotional_reading_links.dart';
import '../../utility/devotional_reminder.dart';
import '../../utility/dialog_manager.dart';
import '../../utility/load_error_guidance.dart';
import '../../utility/notifications/notification_permission_prompt.dart';
import '../../widgets/catalog/colored_chip.dart';
import '../../widgets/common/app_empty_state.dart';
import '../../widgets/common/load_progress_body.dart';
import '../../widgets/common/permalink_app_bar_leading.dart';
import '../../widgets/information/info_section_card.dart';
import '../../widgets/quill_editor_wrapper.dart';
import '../../widgets/responsive_content.dart';
import 'devotional_review_page.dart';
import 'edit_devotional_plan_page.dart';

@visibleForTesting
Future<DevotionalPlan?> Function()? debugDevotionalFetchPlan;

@visibleForTesting
Future<DevotionalDay?> Function(String date)? debugDevotionalFetchDay;

@visibleForTesting
Future<DevotionalMember?> Function(String userId)? debugDevotionalFetchMember;

@visibleForTesting
Future<DevotionalJournalEntry?> Function({
  required String userId,
  required String date,
})? debugDevotionalFetchJournal;

@visibleForTesting
Future<Map<String, DevotionalProgress>> Function({
  required String userId,
  required Iterable<String> dates,
})? debugDevotionalFetchProgress;

@visibleForTesting
Future<Map<String, DevotionalDay>> Function(Iterable<String> dates)?
    debugDevotionalFetchDays;

@visibleForTesting
Future<void> Function()? debugDevotionalOptIn;

@visibleForTesting
Future<void> Function({
  required bool enabled,
  required String time,
})? debugDevotionalSaveReminder;

@visibleForTesting
Future<void> Function({
  required String userId,
  required String date,
  required List<dynamic> body,
})? debugDevotionalSaveDraft;

@visibleForTesting
Future<void> Function({
  required String userId,
  required String date,
  required List<dynamic> body,
})? debugDevotionalSubmit;

/// Personal journal: today's church chapter, drafts, and the late-log week.
class DevotionalsPage extends StatefulWidget {
  const DevotionalsPage({
    super.key,
    this.date,
  });

  /// London `yyyy-MM-dd`. Null opens today.
  final String? date;

  @override
  State<DevotionalsPage> createState() => _DevotionalsPageState();
}

class _DevotionalsPageState extends State<DevotionalsPage> {
  final DevotionalDBManager _db = DevotionalDBManager();
  final CloudFunctionManager _functions = CloudFunctionManager();
  final GlobalKey<QuillEditorWidgetState> _editorKey =
      GlobalKey<QuillEditorWidgetState>();

  bool _loading = true;
  bool _saving = false;
  bool _savingDraft = false;
  bool _submitting = false;
  Object? _error;
  bool _started = false;
  bool _optedIn = false;
  bool _canStart = false;
  bool _reminderEnabled = false;
  String _reminderTime = DevotionalReminder.defaultTime;
  DevotionalPlan? _plan;
  DevotionalDay? _day;
  DevotionalJournalEntry? _journal;
  Map<String, DevotionalProgress> _progress = const {};
  Map<String, DevotionalDay> _recentDays = const {};
  List<dynamic> _body = DevotionalJournalTemplate.defaultJson(
    date: DevotionalLondonDate.todayIso(),
  );
  String _translationId = DevotionalReadingLinks.defaultTranslationId;
  String _openDate = '';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final appContext = Provider.of<AppContext>(context, listen: false);
    _translationId = appContext.sharedPref.devotionalTranslation;
    _load();
  }

  String get _today => DevotionalLondonDate.todayIso();

  String get _requestedDate {
    final raw = (widget.date ?? '').trim();
    if (raw.isEmpty) return _today;
    return raw;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final appContext = Provider.of<AppContext>(context, listen: false);
      final user = appContext.currentUser;
      await CellGroupRosterCache.ensureLoaded(
        appContext.allCellGroups.map((group) => group.id),
      );
      final memberGroups = CellGroupRosterCache.groupsForUser(
        user: user,
        catalogue: appContext.allCellGroups,
      );
      final listedLeader = DevotionalAccess.isListedLeader(
        user: user,
        groups: appContext.allCellGroups,
      );
      final canStart = DevotionalAccess.canStart(
        user: user,
        guest: appContext.isCurrentUserGuest,
        belongsToCellGroup: memberGroups.isNotEmpty,
        listedLeader: listedLeader,
      );
      final plan = debugDevotionalFetchPlan != null
          ? await debugDevotionalFetchPlan!()
          : await _db.fetchPlan();
      final member = debugDevotionalFetchMember != null
          ? await debugDevotionalFetchMember!(user.id)
          : await _db.fetchMember(user.id);
      final optedIn = member?.optedIn == true;
      final reminderEnabled = member?.reminderEnabled == true;
      final reminderTime =
          member?.reminderTime ?? DevotionalReminder.defaultTime;
      final window = DevotionalLondonDate.recentWindow(today: _today);
      var openDate = _requestedDate;
      if (!DevotionalLondonDate.inLateWindow(openDate, today: _today)) {
        openDate = _today;
      }
      DevotionalDay? day;
      DevotionalJournalEntry? journal;
      Map<String, DevotionalProgress> progress = const {};
      Map<String, DevotionalDay> recentDays = const {};
      if (optedIn) {
        day = debugDevotionalFetchDay != null
            ? await debugDevotionalFetchDay!(openDate)
            : await _db.fetchDay(openDate);
        journal = debugDevotionalFetchJournal != null
            ? await debugDevotionalFetchJournal!(
                userId: user.id,
                date: openDate,
              )
            : await _db.fetchJournal(userId: user.id, date: openDate);
        progress = debugDevotionalFetchProgress != null
            ? await debugDevotionalFetchProgress!(
                userId: user.id,
                dates: window,
              )
            : await _db.fetchProgressForDates(userId: user.id, dates: window);
        recentDays = debugDevotionalFetchDays != null
            ? await debugDevotionalFetchDays!(window)
            : await _db.fetchDays(window);
      }
      if (!mounted) return;
      final opening = journal?.submitted == true
          ? journal!.body.toList()
          : DevotionalJournalTemplate.openingBody(
              date: openDate,
              stored: journal?.body,
            );
      setState(() {
        _canStart = canStart;
        _optedIn = optedIn;
        _reminderEnabled = reminderEnabled;
        _reminderTime = reminderTime;
        _plan = plan;
        _day = day;
        _journal = journal == null
            ? null
            : DevotionalJournalEntry(
                date: journal.date,
                body: opening,
                updatedAt: journal.updatedAt,
                submittedAt: journal.submittedAt,
              );
        _progress = progress;
        _recentDays = recentDays;
        _openDate = openDate;
        _body = opening;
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

  List<dynamic> _currentBody() {
    return _editorKey.currentState?.getDocumentJson() ?? _body;
  }

  bool get _submitted => _journal?.submitted == true;

  bool get _dirty {
    if (_submitted) return false;
    return DevotionalJournalTemplate.normalize(_currentBody()) !=
        DevotionalJournalTemplate.normalize(_journal?.body ?? _body);
  }

  Future<bool> _confirmLeave() async {
    if (!_dirty) return true;
    return DialogManager.discardChanges(context: context);
  }

  Future<void> _optIn() async {
    setState(() => _saving = true);
    try {
      if (debugDevotionalOptIn != null) {
        await debugDevotionalOptIn!();
      } else {
        await _functions.optInDevotional();
      }
      if (!mounted) return;
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalOptIn();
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

  Future<void> _saveDraft() async {
    final appContext = Provider.of<AppContext>(context, listen: false);
    final body = _currentBody();
    setState(() {
      _saving = true;
      _savingDraft = true;
    });
    try {
      if (debugDevotionalSaveDraft != null) {
        await debugDevotionalSaveDraft!(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      } else {
        await _db.saveDraft(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      }
      if (!mounted) return;
      setState(() {
        _body = body;
        _journal = DevotionalJournalEntry(
          date: _openDate,
          body: body,
          updatedAt: DateTime.now(),
        );
        _progress = {
          ..._progress,
          _openDate: DevotionalProgress(
            date: _openDate,
            startedAt: _progress[_openDate]?.startedAt ?? DateTime.now(),
            submittedAt: _progress[_openDate]?.submittedAt,
            updatedAt: DateTime.now(),
          ),
        };
      });
      DialogManager.showSnackBar(
        context: context,
        message: AppLocalizations.of(context)!.devotionalsDraftSaved,
      );
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _savingDraft = false;
        });
      }
    }
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context)!;
    final body = _currentBody();
    if (!DevotionalJournalTemplate.differsFromDefault(body, date: _openDate)) {
      return;
    }
    final confirmed = await DialogManager.showConfirmationDialog(
      context: context,
      title: l10n.devotionalsSubmitConfirmTitle,
      content: l10n.devotionalsSubmitConfirmBody,
      confirmText: l10n.devotionalsSubmit,
    );
    if (!confirmed || !mounted) return;
    final appContext = Provider.of<AppContext>(context, listen: false);
    setState(() {
      _saving = true;
      _submitting = true;
    });
    try {
      if (debugDevotionalSubmit != null) {
        await debugDevotionalSubmit!(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      } else {
        await _db.submit(
          userId: appContext.currentUser.id,
          date: _openDate,
          body: body,
        );
      }
      if (!mounted) return;
      appContext.analytics.logDevotionalSubmit(_openDate);
      final now = DateTime.now();
      setState(() {
        _body = body;
        _journal = DevotionalJournalEntry(
          date: _openDate,
          body: body,
          updatedAt: now,
          submittedAt: now,
        );
        _progress = {
          ..._progress,
          _openDate: DevotionalProgress(
            date: _openDate,
            startedAt: _progress[_openDate]?.startedAt ?? now,
            submittedAt: now,
            updatedAt: now,
          ),
        };
      });
      DialogManager.showSnackBar(
        context: context,
        message: l10n.devotionalsSubmittedSnack,
      );
    } catch (error) {
      if (!mounted) return;
      DialogManager.showSnackBar(
        context: context,
        message: '$error',
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _submitting = false;
        });
      }
    }
  }

  Future<void> _openChapter({required bool gateway}) async {
    final chapter = _day?.chapterRef;
    if (chapter == null) return;
    final translation = DevotionalReadingLinks.byId(_translationId);
    final primary = gateway
        ? DevotionalReadingLinks.bibleGatewayUrl(
            chapter: chapter,
            translation: translation,
          )
        : DevotionalReadingLinks.youVersionUrl(
            chapter: chapter,
            translation: translation,
          );
    var opened = false;
    try {
      opened = await launchUrlString(
        primary,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      opened = false;
    }
    if (!opened && !gateway) {
      try {
        opened = await launchUrlString(
          DevotionalReadingLinks.bibleGatewayUrl(
            chapter: chapter,
            translation: translation,
          ),
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        opened = false;
      }
    }
    if (!mounted) return;
    if (opened) {
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalRead(translation.id);
      return;
    }
    DialogManager.showSnackBar(
      context: context,
      message: AppLocalizations.of(context)!.devotionalsReadFailed,
      isError: true,
    );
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
      await _functions.advanceDevotionalPlanNow();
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

  Future<void> _saveReminder({
    required bool enabled,
    required String time,
  }) async {
    final clock = DevotionalReminder.normalizeTime(time);
    setState(() => _saving = true);
    try {
      if (enabled && debugDevotionalSaveReminder == null && mounted) {
        final appContext = Provider.of<AppContext>(context, listen: false);
        await NotificationPermissionPrompt.maybePromptAfterAuth(
          context: context,
          prefs: appContext.sharedPref,
          authId: appContext.currentUser.authID,
        );
      }
      if (debugDevotionalSaveReminder != null) {
        await debugDevotionalSaveReminder!(enabled: enabled, time: clock);
      } else {
        await _functions.setDevotionalReminder(
          enabled: enabled,
          time: clock,
        );
      }
      if (!mounted) return;
      Provider.of<AppContext>(context, listen: false)
          .analytics
          .logDevotionalReminder(enabled: enabled);
      setState(() {
        _reminderEnabled = enabled;
        _reminderTime = clock;
      });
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

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: DevotionalReminder.timeOfDay(_reminderTime),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null || !mounted) return;
    await _saveReminder(
      enabled: true,
      time: DevotionalReminder.fromTimeOfDay(picked),
    );
  }

  Future<void> _openPlanDate(String date) async {
    if (date == _openDate) return;
    if (!await _confirmLeave()) return;
    if (!mounted) return;
    await AppLinks.openPersonalDevotionalDay(context, date: date);
    if (mounted) _load();
  }

  String _statusLabel(AppLocalizations l10n, String date) {
    final row = _progress[date];
    if (row?.submitted == true) return l10n.devotionalsSubmitted;
    if (row?.started == true) return l10n.devotionalsDraft;
    return l10n.devotionalsNotStarted;
  }

  String _formatDate(String iso) {
    final parsed = DevotionalLondonDate.parseIso(iso);
    if (parsed == null) return iso;
    return DateFormat.MMMEd().format(
      DateTime(parsed.year, parsed.month, parsed.day),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final appContext = Provider.of<AppContext>(context, listen: false);
    context.select((AppContext c) => c.sessionEpoch);
    final isAdmin = appContext.currentUser.canManageVolunteers;
    final requested = _requestedDate;
    final outsideWindow = requested.isNotEmpty &&
        widget.date != null &&
        !DevotionalLondonDate.inLateWindow(requested, today: _today);

    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final navigator = Navigator.of(context);
        if (await _confirmLeave() && mounted) {
          navigator.pop();
        }
      },
      child: Scaffold(
        backgroundColor: colorScheme.surface,
        body: CustomScrollView(
          slivers: [
            SliverAppBar.large(
              backgroundColor: colorScheme.surface,
              surfaceTintColor: colorScheme.surfaceTint,
              leading: PermalinkAppBarLeading.homeOrNull(
                context,
                onLeave: _confirmLeave,
              ),
              title: Text(l10n.devotionalsTitle),
            ),
            if (_loading)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.devotionalsLoading,
                  completedSteps: 0,
                  totalSteps: 1,
                ),
              )
            else if (_error != null)
              SliverFillRemaining(
                hasScrollBody: false,
                child: LoadProgressBody(
                  message: l10n.devotionalsLoading,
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
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: _buildBody(
                      l10n: l10n,
                      isAdmin: isAdmin,
                      outsideWindow: outsideWindow,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody({
    required AppLocalizations l10n,
    required bool isAdmin,
    required bool outsideWindow,
  }) {
    final user = Provider.of<AppContext>(context, listen: false).currentUser;
    if (!DevotionalAccess.showsJournal(
      guest: false,
      profileActive: user.isProfileActive,
      placeholder: user.isPlaceholder,
    )) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsUnavailableTitle,
        body: l10n.devotionalsUnavailableBody,
      );
    }
    if (outsideWindow) {
      return AppEmptyState(
        icon: Icons.menu_book_outlined,
        title: l10n.devotionalsTitle,
        body: l10n.devotionalsOutsideWindow,
      );
    }
    if (!_optedIn) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isAdmin) _adminPlanCard(l10n),
          if (_showsReview()) ...[
            _reviewCard(l10n),
            const SizedBox(height: 16),
          ],
          AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: _canStart
                ? l10n.devotionalsOptInTitle
                : l10n.devotionalsNeedGroupTitle,
            body: _canStart
                ? l10n.devotionalsOptInBody
                : l10n.devotionalsNeedGroupBody,
            action: _canStart
                ? FilledButton(
                    onPressed: _saving ? null : _optIn,
                    child: Text(l10n.devotionalsOptInAction),
                  )
                : null,
          ),
        ],
      );
    }

    final plan = _plan;
    if (plan == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isAdmin) _adminPlanCard(l10n),
          if (_showsReview()) ...[
            _reviewCard(l10n),
            const SizedBox(height: 16),
          ],
          AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: l10n.devotionalsPlanMissingTitle,
            body: l10n.devotionalsPlanMissingBody,
          ),
        ],
      );
    }
    if (DevotionalLondonDate.daysBetween(_today, plan.startDate) > 0) {
      return Column(
        children: [
          if (isAdmin) _adminPlanCard(l10n),
          if (_showsReview()) ...[
            _reviewCard(l10n),
            const SizedBox(height: 16),
          ],
          AppEmptyState(
            icon: Icons.menu_book_outlined,
            title: l10n.devotionalsTitle,
            body: l10n.devotionalsPlanStartsOn(_formatDate(plan.startDate)),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isAdmin) ...[
          _adminPlanCard(l10n),
          const SizedBox(height: 16),
        ],
        if (_showsReview()) ...[
          _reviewCard(l10n),
          const SizedBox(height: 16),
        ],
        _chapterCard(l10n),
        const SizedBox(height: 16),
        _reminderCard(l10n),
        const SizedBox(height: 16),
        _journalCard(l10n),
        const SizedBox(height: 16),
        _recentCard(l10n),
      ],
    );
  }

  bool _showsReview() {
    final appContext = Provider.of<AppContext>(context, listen: false);
    return DevotionalAccess.showsLeaderReview(
      user: appContext.currentUser,
      guest: appContext.isCurrentUserGuest,
      groups: appContext.allCellGroups,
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

  Widget _adminPlanCard(AppLocalizations l10n) {
    final started = _plan?.hasStart == true;
    return InfoSectionCard(
      icon: Icons.tune_rounded,
      title: l10n.devotionalsPlanTitle,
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

  Widget _chapterCard(AppLocalizations l10n) {
    final day = _day;
    if (day == null || day.chapterRef == null) {
      return InfoSectionCard(
        icon: Icons.menu_book_outlined,
        title: _openDate == _today
            ? l10n.devotionalsToday
            : _formatDate(_openDate),
        content: Text(
          _openDate == _today
              ? l10n.devotionalsChapterNotReady
              : l10n.devotionalsChapterNotReadyDay,
        ),
      );
    }
    final reference = day.reference;
    return InfoSectionCard(
      icon: Icons.menu_book_outlined,
      title: reference,
      subtitle:
          _openDate == _today ? l10n.devotionalsToday : _formatDate(_openDate),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final row in DevotionalReadingLinks.catalogue)
                ColoredChip(
                  label: row.chipLabel,
                  selected: row.id == _translationId,
                  onTap: () {
                    setState(() => _translationId = row.id);
                    Provider.of<AppContext>(context, listen: false)
                        .sharedPref
                        .setDevotionalTranslation(row.id);
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () => _openChapter(gateway: false),
            child: Text(l10n.devotionalsReadChapter(reference)),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _openChapter(gateway: true),
            child: Text(l10n.devotionalsBibleGateway),
          ),
        ],
      ),
    );
  }

  Widget _reminderCard(AppLocalizations l10n) {
    return InfoSectionCard(
      icon: Icons.notifications_outlined,
      title: l10n.devotionalsReminderTitle,
      subtitle: _reminderEnabled
          ? l10n.devotionalsReminderOn(_reminderTime)
          : l10n.devotionalsReminderOff,
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.devotionalsReminderHelp,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Switch(
              value: _reminderEnabled,
              onChanged: _saving
                  ? null
                  : (value) => _saveReminder(
                        enabled: value,
                        time: _reminderTime,
                      ),
            ),
          ),
          if (_reminderEnabled) ...[
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: _saving ? null : _pickReminderTime,
              child: Text(l10n.devotionalsReminderTime(_reminderTime)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _journalCard(AppLocalizations l10n) {
    final submitted = _submitted;
    return InfoSectionCard(
      icon: Icons.edit_note_rounded,
      title: l10n.devotionalsJournalTitle,
      subtitle: submitted
          ? l10n.devotionalsSubmitted
          : (_progress[_openDate]?.started == true
              ? l10n.devotionalsDraft
              : l10n.devotionalsNotStarted),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (submitted)
            QuillViewerWidget(jsonContent: _body)
          else
            QuillEditorWidget(
              key: _editorKey,
              jsonContent: _body,
              expands: false,
              minHeight: 220,
              maxHeight: 420,
              showImageButton: false,
              onDocumentChanged: (json) => _body = json,
            ),
          if (!submitted) ...[
            const SizedBox(height: 12),
            FilledButton.tonal(
              onPressed: _saving ? null : _saveDraft,
              child: _savingDraft
                  ? _savingButtonChild(l10n.devotionalsSavingDraft)
                  : Text(l10n.devotionalsSaveDraft),
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: _saving ||
                      !DevotionalJournalTemplate.differsFromDefault(
                        _currentBody(),
                        date: _openDate,
                      )
                  ? null
                  : _submit,
              child: _submitting
                  ? _savingButtonChild(l10n.devotionalsSubmitting)
                  : Text(l10n.devotionalsSubmit),
            ),
          ],
        ],
      ),
    );
  }

  Widget _savingButtonChild(String label) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Text(label),
      ],
    );
  }

  Widget _recentCard(AppLocalizations l10n) {
    final window = DevotionalLondonDate.recentWindow(today: _today);
    return InfoSectionCard(
      icon: Icons.calendar_view_week_outlined,
      title: l10n.devotionalsRecentDays,
      content: Column(
        children: [
          for (final date in window)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: date == _openDate
                    ? Theme.of(context)
                        .colorScheme
                        .primaryContainer
                        .withValues(alpha: 0.45)
                    : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => _openPlanDate(date),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                date == _today
                                    ? l10n.devotionalsToday
                                    : _formatDate(date),
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w600),
                              ),
                              Text(
                                _recentDays[date]?.reference ??
                                    (date == _today
                                        ? l10n.devotionalsChapterNotReady
                                        : l10n.devotionalsChapterNotReadyDay),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ],
                          ),
                        ),
                        Text(_statusLabel(l10n, date)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
